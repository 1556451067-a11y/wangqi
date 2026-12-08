/**
 * RDB 持久化（SPEC §6.1）
 *
 * 设计：
 * - qiju.db / SecurityLevel.S1 / version 1，4 张表（rule / device_state / trigger_log / scenario）；
 * - init 幂等（重复调用复用同一个 Promise），任何异常 catch 后写入 lastError 并使 isReady()=false，
 *   由 Repository 降级为内存数据，绝不把异常抛给 UI；
 * - 采用 executeSql + querySql（显式 SQL + 绑定参数），避免 ValuesBucket 类型差异；
 * - 事务：beginTransaction / commit / rollBack，保存联动结果（设备+日志+规则）时使用；
 * - 日志只保留最近 200 条（插入后裁剪）。
 */
import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { DeviceState, deviceFromParts } from '../model/Device';
import { envToJson } from '../model/Env';
import { Rule, ruleActionsJson, ruleConditionsJson, ruleFromParts } from '../model/Rule';
import {
  actionListToJson,
  changeListToJson,
  conflictListToJson,
  logFromParts,
  stringListToJson,
  TriggerLog
} from '../model/Log';
import { Scenario, scenarioEnvJson, scenarioFromParts } from '../model/Scenario';

export class DbTable {
  static readonly RULE: string = 'rule';
  static readonly DEVICE_STATE: string = 'device_state';
  static readonly TRIGGER_LOG: string = 'trigger_log';
  static readonly SCENARIO: string = 'scenario';
}

const DB_NAME: string = 'qiju.db';
const DB_VERSION: number = 1;
const LOG_KEEP: number = 200;

/** SPEC 6.1 建表 SQL（与报告/需求说明书逐字段一致） */
export class DbSql {
  static readonly CREATE_RULE: string =
    'CREATE TABLE IF NOT EXISTS rule (id TEXT PRIMARY KEY, name TEXT NOT NULL, enabled INTEGER NOT NULL, priority INTEGER NOT NULL, match_mode TEXT NOT NULL, conditions TEXT NOT NULL, actions TEXT NOT NULL, created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL, last_triggered_at INTEGER NOT NULL DEFAULT 0, trigger_count INTEGER NOT NULL DEFAULT 0)';
  static readonly CREATE_DEVICE: string =
    'CREATE TABLE IF NOT EXISTS device_state (device_id TEXT PRIMARY KEY, type TEXT NOT NULL, name TEXT NOT NULL, power INTEGER NOT NULL, brightness INTEGER NOT NULL, color_temp INTEGER NOT NULL, target_temp REAL NOT NULL, ac_mode TEXT NOT NULL, open_percent INTEGER NOT NULL, level INTEGER NOT NULL, updated_at INTEGER NOT NULL)';
  static readonly CREATE_LOG: string =
    'CREATE TABLE IF NOT EXISTS trigger_log (id TEXT PRIMARY KEY, ts INTEGER NOT NULL, source TEXT NOT NULL, scenario_name TEXT NOT NULL, env TEXT NOT NULL, matched_rule_ids TEXT NOT NULL, matched_rule_names TEXT NOT NULL, actions TEXT NOT NULL, changes TEXT NOT NULL, conflicts TEXT NOT NULL, trigger_count INTEGER NOT NULL)';
  static readonly CREATE_SCENARIO: string =
    'CREATE TABLE IF NOT EXISTS scenario (id TEXT PRIMARY KEY, name TEXT NOT NULL, description TEXT NOT NULL, icon TEXT NOT NULL, env TEXT NOT NULL, is_preset INTEGER NOT NULL, created_at INTEGER NOT NULL)';
}

export class Database {
  private static sInstance: Database | null = null;

  static instance(): Database {
    if (Database.sInstance === null) {
      Database.sInstance = new Database();
    }
    return Database.sInstance;
  }

  private store: relationalStore.RdbStore | null = null;
  private initPromise: Promise<boolean> | null = null;
  private ready: boolean = false;
  lastError: string = '';

  isReady(): boolean {
    return this.ready;
  }

  /** 幂等初始化：重复/并发调用共用同一个 Promise；失败后允许下次重试 */
  async init(context: common.Context): Promise<boolean> {
    if (this.ready) {
      return true;
    }
    if (this.initPromise !== null) {
      return this.initPromise;
    }
    this.initPromise = this.doInit(context);
    const ok: boolean = await this.initPromise;
    if (!ok) {
      this.initPromise = null;
    }
    return ok;
  }

  private async doInit(context: common.Context): Promise<boolean> {
    try {
      const store: relationalStore.RdbStore = await relationalStore.getRdbStore(context, {
        name: DB_NAME,
        securityLevel: relationalStore.SecurityLevel.S1
      });
      await store.executeSql(DbSql.CREATE_RULE);
      await store.executeSql(DbSql.CREATE_DEVICE);
      await store.executeSql(DbSql.CREATE_LOG);
      await store.executeSql(DbSql.CREATE_SCENARIO);
      this.store = store;
      this.ready = true;
      this.lastError = '';
      return true;
    } catch (err) {
      const e = err as BusinessError;
      this.store = null;
      this.ready = false;
      this.lastError = '数据库初始化失败：' + e.message;
      return false;
    }
  }

  /** 执行写 SQL；失败只记录 lastError 并返回 false */
  private async exec(sql: string, args: relationalStore.ValueType[]): Promise<boolean> {
    if (!this.ready || this.store === null) {
      return false;
    }
    try {
      await this.store.executeSql(sql, args);
      return true;
    } catch (err) {
      const e = err as BusinessError;
      this.lastError = '写入失败：' + e.message;
      return false;
    }
  }

  private async query(sql: string,
    args: relationalStore.ValueType[]): Promise<relationalStore.ResultSet | null> {
    if (!this.ready || this.store === null) {
      return null;
    }
    try {
      return await this.store.querySql(sql, args);
    } catch (err) {
      const e = err as BusinessError;
      this.lastError = '查询失败：' + e.message;
      return null;
    }
  }

  /** 事务包装：work 内部使用本类方法即可（同一 RdbStore 连接） */
  async runInTransaction(work: () => Promise<void>): Promise<boolean> {
    if (!this.ready || this.store === null) {
      return false;
    }
    const store: relationalStore.RdbStore = this.store;
    try {
      store.beginTransaction();
      await work();
      store.commit();
      return true;
    } catch (err) {
      const e = err as BusinessError;
      try {
        store.rollBack();
      } catch (err2) {
        // 回滚失败只记录错误，不改变降级语义
        this.lastError = '事务回滚失败';
      }
      this.lastError = '事务失败：' + e.message;
      return false;
    }
  }

  // ===== 规则 =====

  async loadRules(): Promise<Rule[]> {
    const list: Rule[] = [];
    const rs: relationalStore.ResultSet | null = await this.query(
      'SELECT id, name, enabled, priority, match_mode, conditions, actions, created_at, updated_at, last_triggered_at, trigger_count FROM rule ORDER BY priority DESC, created_at ASC, id ASC',
      []);
    if (rs === null) {
      return list;
    }
    try {
      while (rs.goToNextRow()) {
        list.push(ruleFromParts(
          rs.getString(rs.getColumnIndex('id')),
          rs.getString(rs.getColumnIndex('name')),
          rs.getLong(rs.getColumnIndex('enabled')) !== 0,
          rs.getLong(rs.getColumnIndex('priority')),
          rs.getString(rs.getColumnIndex('match_mode')),
          rs.getString(rs.getColumnIndex('conditions')),
          rs.getString(rs.getColumnIndex('actions')),
          rs.getLong(rs.getColumnIndex('created_at')),
          rs.getLong(rs.getColumnIndex('updated_at')),
          rs.getLong(rs.getColumnIndex('last_triggered_at')),
          rs.getLong(rs.getColumnIndex('trigger_count'))
        ));
      }
    } catch (err) {
      const e = err as BusinessError;
      this.lastError = '规则读取失败：' + e.message;
    } finally {
      rs.close();
    }
    return list;
  }

  async saveRule(rule: Rule): Promise<boolean> {
    const args: relationalStore.ValueType[] = [
      rule.id, rule.name, rule.enabled ? 1 : 0, rule.priority, rule.matchMode,
      ruleConditionsJson(rule), ruleActionsJson(rule), rule.createdAt, rule.updatedAt,
      rule.lastTriggeredAt, rule.triggerCount
    ];
    return this.exec(
      'INSERT OR REPLACE INTO rule (id, name, enabled, priority, match_mode, conditions, actions, created_at, updated_at, last_triggered_at, trigger_count) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      args);
  }

  async deleteRule(id: string): Promise<boolean> {
    const args: relationalStore.ValueType[] = [id];
    return this.exec('DELETE FROM rule WHERE id = ?', args);
  }

  // ===== 设备状态 =====

  async loadDevices(): Promise<DeviceState[]> {
    const list: DeviceState[] = [];
    const rs: relationalStore.ResultSet | null = await this.query(
      'SELECT device_id, type, name, power, brightness, color_temp, target_temp, ac_mode, open_percent, level, updated_at FROM device_state ORDER BY device_id ASC',
      []);
    if (rs === null) {
      return list;
    }
    try {
      while (rs.goToNextRow()) {
        list.push(deviceFromParts(
          rs.getString(rs.getColumnIndex('device_id')),
          rs.getString(rs.getColumnIndex('type')),
          rs.getString(rs.getColumnIndex('name')),
          rs.getLong(rs.getColumnIndex('power')),
          rs.getLong(rs.getColumnIndex('brightness')),
          rs.getLong(rs.getColumnIndex('color_temp')),
          rs.getDouble(rs.getColumnIndex('target_temp')),
          rs.getString(rs.getColumnIndex('ac_mode')),
          rs.getLong(rs.getColumnIndex('open_percent')),
          rs.getLong(rs.getColumnIndex('level')),
          rs.getLong(rs.getColumnIndex('updated_at'))
        ));
      }
    } catch (err) {
      const e = err as BusinessError;
      this.lastError = '设备状态读取失败：' + e.message;
    } finally {
      rs.close();
    }
    return list;
  }

  async saveDevice(device: DeviceState): Promise<boolean> {
    const args: relationalStore.ValueType[] = [
      device.id, device.type, device.name, device.power ? 1 : 0, Math.round(device.brightness),
      Math.round(device.colorTemp), device.targetTemp, device.acMode,
      Math.round(device.openPercent), Math.round(device.level), device.updatedAt
    ];
    return this.exec(
      'INSERT OR REPLACE INTO device_state (device_id, type, name, power, brightness, color_temp, target_temp, ac_mode, open_percent, level, updated_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      args);
  }

  async saveDevices(list: DeviceState[]): Promise<boolean> {
    let allOk: boolean = true;
    for (let i = 0; i < list.length; i++) {
      const ok: boolean = await this.saveDevice(list[i]);
      if (!ok) {
        allOk = false;
      }
    }
    return allOk;
  }

  // ===== 执行日志 =====

  async loadLogs(limit: number): Promise<TriggerLog[]> {
    const list: TriggerLog[] = [];
    const args: relationalStore.ValueType[] = [limit];
    const rs: relationalStore.ResultSet | null = await this.query(
      'SELECT id, ts, source, scenario_name, env, matched_rule_ids, matched_rule_names, actions, changes, conflicts, trigger_count FROM trigger_log ORDER BY ts DESC LIMIT ?',
      args);
    if (rs === null) {
      return list;
    }
    try {
      while (rs.goToNextRow()) {
        list.push(logFromParts(
          rs.getString(rs.getColumnIndex('id')),
          rs.getLong(rs.getColumnIndex('ts')),
          rs.getString(rs.getColumnIndex('source')),
          rs.getString(rs.getColumnIndex('scenario_name')),
          rs.getString(rs.getColumnIndex('env')),
          rs.getString(rs.getColumnIndex('matched_rule_ids')),
          rs.getString(rs.getColumnIndex('matched_rule_names')),
          rs.getString(rs.getColumnIndex('actions')),
          rs.getString(rs.getColumnIndex('changes')),
          rs.getString(rs.getColumnIndex('conflicts')),
          rs.getLong(rs.getColumnIndex('trigger_count'))
        ));
      }
    } catch (err) {
      const e = err as BusinessError;
      this.lastError = '日志读取失败：' + e.message;
    } finally {
      rs.close();
    }
    return list;
  }

  async saveLog(log: TriggerLog): Promise<boolean> {
    const args: relationalStore.ValueType[] = [
      log.id, log.ts, log.source, log.scenarioName, envToJson(log.env),
      stringListToJson(log.matchedRuleIds), stringListToJson(log.matchedRuleNames),
      actionListToJson(log.actions), changeListToJson(log.changes),
      conflictListToJson(log.conflicts), log.triggerCount
    ];
    const ok: boolean = await this.exec(
      'INSERT OR REPLACE INTO trigger_log (id, ts, source, scenario_name, env, matched_rule_ids, matched_rule_names, actions, changes, conflicts, trigger_count) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      args);
    if (ok) {
      await this.trimLogs(LOG_KEEP);
    }
    return ok;
  }

  /** 只保留最近 keep 条日志 */
  async trimLogs(keep: number): Promise<boolean> {
    const args: relationalStore.ValueType[] = [keep];
    return this.exec(
      'DELETE FROM trigger_log WHERE id NOT IN (SELECT id FROM trigger_log ORDER BY ts DESC, id DESC LIMIT ?)',
      args);
  }

  async clearLogs(): Promise<boolean> {
    return this.exec('DELETE FROM trigger_log', []);
  }

  // ===== 场景 =====

  async loadScenarios(): Promise<Scenario[]> {
    const list: Scenario[] = [];
    const rs: relationalStore.ResultSet | null = await this.query(
      'SELECT id, name, description, icon, env, is_preset, created_at FROM scenario ORDER BY is_preset DESC, created_at ASC, id ASC',
      []);
    if (rs === null) {
      return list;
    }
    try {
      while (rs.goToNextRow()) {
        list.push(scenarioFromParts(
          rs.getString(rs.getColumnIndex('id')),
          rs.getString(rs.getColumnIndex('name')),
          rs.getString(rs.getColumnIndex('description')),
          rs.getString(rs.getColumnIndex('icon')),
          rs.getString(rs.getColumnIndex('env')),
          rs.getLong(rs.getColumnIndex('is_preset')) !== 0,
          rs.getLong(rs.getColumnIndex('created_at'))
        ));
      }
    } catch (err) {
      const e = err as BusinessError;
      this.lastError = '场景读取失败：' + e.message;
    } finally {
      rs.close();
    }
    return list;
  }

  async saveScenario(scenario: Scenario): Promise<boolean> {
    const args: relationalStore.ValueType[] = [
      scenario.id, scenario.name, scenario.description, scenario.icon, scenarioEnvJson(scenario),
      scenario.isPreset ? 1 : 0, scenario.createdAt
    ];
    return this.exec(
      'INSERT OR REPLACE INTO scenario (id, name, description, icon, env, is_preset, created_at) VALUES (?, ?, ?, ?, ?, ?, ?)',
      args);
  }

  async deleteScenario(id: string): Promise<boolean> {
    const args: relationalStore.ValueType[] = [id];
    return this.exec('DELETE FROM scenario WHERE id = ?', args);
  }

  // ===== 重置 =====

  async resetAll(): Promise<boolean> {
    let ok: boolean = true;
    if (!(await this.exec('DELETE FROM rule', []))) {
      ok = false;
    }
    if (!(await this.exec('DELETE FROM device_state', []))) {
      ok = false;
    }
    if (!(await this.exec('DELETE FROM trigger_log', []))) {
      ok = false;
    }
    if (!(await this.exec('DELETE FROM scenario', []))) {
      ok = false;
    }
    return ok;
  }
}

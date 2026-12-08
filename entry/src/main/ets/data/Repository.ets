/**
 * 仓储门面（SPEC §6.3）
 *
 * 职责：
 * - 组合 Database（RDB）与 PreferenceStore（Preferences），对上层只暴露业务语义方法；
 * - 所有异常在内部 catch，返回安全默认值（空数组/false），禁止把异常抛到 UI；
 * - DB 不可用/读取失败时降级为「内存镜像」模式：页面照常读写，顶部错误条由 AppStore.dbError 展示；
 * - seedIfNeeded：首次启动或库被清空时播种 5 设备/5 规则/4 场景，并写 seed_version。
 */
import { common } from '@kit.AbilityKit';
import { DeviceState } from '../model/Device';
import { Rule } from '../model/Rule';
import { TriggerLog } from '../model/Log';
import { Scenario } from '../model/Scenario';
import { AppSettings } from '../model/Settings';
import { SeedData } from '../core/SeedData';
import { Database } from './Database';
import { PreferenceStore } from './PreferenceStore';

const LOG_KEEP: number = 200;

export class Repository {
  private static sInstance: Repository | null = null;

  static instance(): Repository {
    if (Repository.sInstance === null) {
      Repository.sInstance = new Repository();
    }
    return Repository.sInstance;
  }

  private db: Database = Database.instance();
  private prefs: PreferenceStore = PreferenceStore.instance();
  private initialized: boolean = false;
  private memoryMode: boolean = false;
  lastError: string = '';

  // 内存镜像：DB 降级时的数据源，同时作为最近一次读取的缓存
  private memRules: Rule[] = [];
  private memDevices: DeviceState[] = [];
  private memLogs: TriggerLog[] = [];
  private memScenarios: Scenario[] = [];

  async init(context: common.UIAbilityContext): Promise<boolean> {
    if (this.initialized) {
      return this.db.isReady() || this.memoryMode;
    }
    const dbOk: boolean = await this.db.init(context);
    const prefOk: boolean = await this.prefs.init(context);
    this.memoryMode = !dbOk;
    if (!dbOk) {
      this.lastError = this.db.lastError;
    } else if (!prefOk) {
      this.lastError = this.prefs.lastError;
    }
    this.initialized = true;
    return dbOk;
  }

  isDbReady(): boolean {
    return this.db.isReady();
  }

  isMemoryMode(): boolean {
    return this.memoryMode;
  }

  private noteDbError(): void {
    if (this.db.lastError.length > 0) {
      this.lastError = this.db.lastError;
    }
  }

  private cloneRules(list: Rule[]): Rule[] {
    const out: Rule[] = [];
    for (let i = 0; i < list.length; i++) {
      out.push(list[i].clone());
    }
    return out;
  }

  private cloneDevices(list: DeviceState[]): DeviceState[] {
    const out: DeviceState[] = [];
    for (let i = 0; i < list.length; i++) {
      out.push(list[i].clone());
    }
    return out;
  }

  private cloneScenarios(list: Scenario[]): Scenario[] {
    const out: Scenario[] = [];
    for (let i = 0; i < list.length; i++) {
      out.push(list[i].clone());
    }
    return out;
  }

  // ===== 规则 =====

  async loadRules(): Promise<Rule[]> {
    if (!this.db.isReady()) {
      return this.cloneRules(this.memRules);
    }
    const list: Rule[] = await this.db.loadRules();
    this.noteDbError();
    this.memRules = this.cloneRules(list);
    return list;
  }

  async upsertRule(rule: Rule): Promise<boolean> {
    this.upsertMemoryRule(rule);
    if (!this.db.isReady()) {
      return true;
    }
    const ok: boolean = await this.db.saveRule(rule);
    if (!ok) {
      this.noteDbError();
    }
    return ok;
  }

  private upsertMemoryRule(rule: Rule): void {
    const list: Rule[] = [];
    let replaced: boolean = false;
    for (let i = 0; i < this.memRules.length; i++) {
      if (this.memRules[i].id === rule.id) {
        list.push(rule.clone());
        replaced = true;
      } else {
        list.push(this.memRules[i]);
      }
    }
    if (!replaced) {
      list.push(rule.clone());
    }
    this.memRules = list;
  }

  async deleteRule(id: string): Promise<boolean> {
    const list: Rule[] = [];
    for (let i = 0; i < this.memRules.length; i++) {
      if (this.memRules[i].id !== id) {
        list.push(this.memRules[i]);
      }
    }
    this.memRules = list;
    if (!this.db.isReady()) {
      return true;
    }
    const ok: boolean = await this.db.deleteRule(id);
    if (!ok) {
      this.noteDbError();
    }
    return ok;
  }

  // ===== 设备状态 =====

  async loadDeviceStates(): Promise<DeviceState[]> {
    if (!this.db.isReady()) {
      return this.cloneDevices(this.memDevices);
    }
    const list: DeviceState[] = await this.db.loadDevices();
    this.noteDbError();
    this.memDevices = this.cloneDevices(list);
    return list;
  }

  async saveDeviceStates(list: DeviceState[]): Promise<boolean> {
    this.memDevices = this.cloneDevices(list);
    if (!this.db.isReady()) {
      return true;
    }
    const ok: boolean = await this.db.saveDevices(list);
    if (!ok) {
      this.noteDbError();
    }
    return ok;
  }

  // ===== 执行日志 =====

  async saveLog(log: TriggerLog): Promise<boolean> {
    this.prependMemoryLog(log);
    if (!this.db.isReady()) {
      return true;
    }
    const ok: boolean = await this.db.saveLog(log);
    if (!ok) {
      this.noteDbError();
    }
    return ok;
  }

  private prependMemoryLog(log: TriggerLog): void {
    const list: TriggerLog[] = [];
    list.push(log);
    for (let i = 0; i < this.memLogs.length && list.length < LOG_KEEP; i++) {
      list.push(this.memLogs[i]);
    }
    this.memLogs = list;
  }

  async loadLogs(limit: number): Promise<TriggerLog[]> {
    if (!this.db.isReady()) {
      const list: TriggerLog[] = [];
      for (let i = 0; i < this.memLogs.length && list.length < limit; i++) {
        list.push(this.memLogs[i]);
      }
      return list;
    }
    const list: TriggerLog[] = await this.db.loadLogs(limit);
    this.noteDbError();
    this.memLogs = list;
    return list;
  }

  async clearLogs(): Promise<boolean> {
    this.memLogs = [];
    if (!this.db.isReady()) {
      return true;
    }
    const ok: boolean = await this.db.clearLogs();
    if (!ok) {
      this.noteDbError();
    }
    return ok;
  }

  /**
   * 联动结果落库（设备 + 日志 + 被触发规则的计数）：使用一个事务保证一致性。
   */
  async saveLinkage(devices: DeviceState[], log: TriggerLog, changedRules: Rule[]): Promise<boolean> {
    this.memDevices = this.cloneDevices(devices);
    this.prependMemoryLog(log);
    for (let i = 0; i < changedRules.length; i++) {
      this.upsertMemoryRule(changedRules[i]);
    }
    if (!this.db.isReady()) {
      return true;
    }
    const ok: boolean = await this.db.runInTransaction(async () => {
      await this.db.saveDevices(devices);
      await this.db.saveLog(log);
      for (let i = 0; i < changedRules.length; i++) {
        await this.db.saveRule(changedRules[i]);
      }
    });
    if (!ok) {
      this.noteDbError();
    }
    return ok;
  }

  // ===== 场景 =====

  async loadScenarios(): Promise<Scenario[]> {
    if (!this.db.isReady()) {
      return this.cloneScenarios(this.memScenarios);
    }
    const list: Scenario[] = await this.db.loadScenarios();
    this.noteDbError();
    this.memScenarios = this.cloneScenarios(list);
    return list;
  }

  async saveScenario(scenario: Scenario): Promise<boolean> {
    const list: Scenario[] = [];
    let replaced: boolean = false;
    for (let i = 0; i < this.memScenarios.length; i++) {
      if (this.memScenarios[i].id === scenario.id) {
        list.push(scenario.clone());
        replaced = true;
      } else {
        list.push(this.memScenarios[i]);
      }
    }
    if (!replaced) {
      list.push(scenario.clone());
    }
    this.memScenarios = list;
    if (!this.db.isReady()) {
      return true;
    }
    const ok: boolean = await this.db.saveScenario(scenario);
    if (!ok) {
      this.noteDbError();
    }
    return ok;
  }

  async deleteScenario(id: string): Promise<boolean> {
    const list: Scenario[] = [];
    for (let i = 0; i < this.memScenarios.length; i++) {
      if (this.memScenarios[i].id !== id) {
        list.push(this.memScenarios[i]);
      }
    }
    this.memScenarios = list;
    if (!this.db.isReady()) {
      return true;
    }
    const ok: boolean = await this.db.deleteScenario(id);
    if (!ok) {
      this.noteDbError();
    }
    return ok;
  }

  // ===== 重置 / 播种 =====

  /** 清空全部业务表并回退 seed_version，下一次 seedIfNeeded 会重新播种 */
  async resetAll(): Promise<boolean> {
    this.memRules = [];
    this.memDevices = [];
    this.memLogs = [];
    this.memScenarios = [];
    await this.prefs.setSeedVersion(0);
    if (!this.db.isReady()) {
      return true;
    }
    const ok: boolean = await this.db.resetAll();
    if (!ok) {
      this.noteDbError();
    }
    return ok;
  }

  /**
   * 首次启动/重置后播种：
   * - seed_version < 当前版本 → 播种；
   * - DB 被清空（规则与设备同时为空）但偏好还在 → 也重新播种。
   * 用户仅删光规则（设备表仍在）时不会误播种。
   */
  async seedIfNeeded(): Promise<boolean> {
    try {
      const seedVersion: number = await this.prefs.getSeedVersion();
      let ruleCount: number = this.memRules.length;
      let deviceCount: number = this.memDevices.length;
      if (this.db.isReady()) {
        const rules: Rule[] = await this.db.loadRules();
        this.memRules = this.cloneRules(rules);
        ruleCount = rules.length;
        const devices: DeviceState[] = await this.db.loadDevices();
        this.memDevices = this.cloneDevices(devices);
        deviceCount = devices.length;
        const scenarios: Scenario[] = await this.db.loadScenarios();
        this.memScenarios = this.cloneScenarios(scenarios);
      }
      const needSeed: boolean = seedVersion < SeedData.SEED_VERSION ||
        (ruleCount === 0 && deviceCount === 0);
      if (!needSeed) {
        return false;
      }
      const devices: DeviceState[] = SeedData.devices();
      const rules: Rule[] = SeedData.rules();
      const scenarios: Scenario[] = SeedData.scenarios();
      if (this.db.isReady()) {
        const ok: boolean = await this.db.runInTransaction(async () => {
          for (let i = 0; i < devices.length; i++) {
            await this.db.saveDevice(devices[i]);
          }
          for (let i = 0; i < rules.length; i++) {
            await this.db.saveRule(rules[i]);
          }
          for (let i = 0; i < scenarios.length; i++) {
            await this.db.saveScenario(scenarios[i]);
          }
        });
        if (!ok) {
          this.noteDbError();
        }
      }
      this.memDevices = this.cloneDevices(devices);
      this.memRules = this.cloneRules(rules);
      this.memScenarios = this.cloneScenarios(scenarios);
      await this.prefs.setSeedVersion(SeedData.SEED_VERSION);
      return true;
    } catch (err) {
      this.lastError = '种子数据播种失败';
      return false;
    }
  }

  // ===== 设置 =====

  async loadSettings(): Promise<AppSettings> {
    const settings: AppSettings = await this.prefs.loadSettings();
    if (this.prefs.lastError.length > 0) {
      this.lastError = this.prefs.lastError;
    }
    return settings;
  }

  async saveSettings(settings: AppSettings): Promise<boolean> {
    const ok: boolean = await this.prefs.saveSettings(settings);
    if (!ok) {
      this.lastError = this.prefs.lastError;
    }
    return ok;
  }
}

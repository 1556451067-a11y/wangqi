/**
 * 全局状态（SPEC §7，ArkUI 状态管理 V2）
 *
 * - @ObservedV2 + @Trace：单一状态源，页面/组件只读它、通过方法改它；
 * - 本类不 import 任何 UI 组件，保证可被 ohosTest/单测引用（虽然测试只用 core）；
 * - init 幂等：Index.aboutToAppear 可能重复调用；
 * - runLinkage：引擎执行 → 更新设备/规则触发计数 → 写日志 → 持久化 → 返回 ExecutionPlan。
 */
import { common } from '@kit.AbilityKit';
import { DeviceProperty, DeviceState } from '../model/Device';
import { EnvMetrics, EnvSpec, MetricType } from '../model/Env';
import {
  Comparator,
  CompareOp,
  emptyExecutionPlan,
  ExecutionPlan,
  MatchMode,
  Rule,
  RuleAction,
  ValidationResult
} from '../model/Rule';
import { TriggerLog } from '../model/Log';
import { Scenario } from '../model/Scenario';
import { AppSettings } from '../model/Settings';
import { RuleEngine } from '../core/RuleEngine';
import { RuleValidator } from '../core/RuleValidator';
import { SeedData } from '../core/SeedData';
import { Repository } from '../data/Repository';

/** 关于页/数据统计（UI 直接读这 5 个字段） */
export interface AppStats {
  ruleCount: number;
  enabledRuleCount: number;
  logCount: number;
  scenarioCount: number;
  launchCount: number;
}

const LOG_KEEP: number = 200;
const TOAST_MS: number = 2000;
const ENV_PERSIST_DEBOUNCE_MS: number = 300;
const CUSTOM_SCENARIO_MAX: number = 8;

@ObservedV2
export class AppStore {
  private static sInstance: AppStore | null = null;

  static instance(): AppStore {
    if (AppStore.sInstance === null) {
      AppStore.sInstance = new AppStore();
    }
    return AppStore.sInstance;
  }

  // ===== 可观察状态 =====
  @Trace env: EnvMetrics = EnvMetrics.safeDefault();
  @Trace devices: DeviceState[] = SeedData.devices();
  @Trace rules: Rule[] = [];
  @Trace logs: TriggerLog[] = [];
  @Trace scenarios: Scenario[] = SeedData.scenarios();
  @Trace settings: AppSettings = new AppSettings();
  @Trace lastPlan: ExecutionPlan | null = null;
  @Trace loading: boolean = true;
  @Trace running: boolean = false;
  @Trace toastMessage: string = '';
  @Trace themeMode: string = 'dark';
  @Trace dbError: string = '';
  @Trace activeScenarioId: string = '';

  // ===== 内部状态（不需要观察） =====
  private repo: Repository = Repository.instance();
  private initialized: boolean = false;
  private initPromise: Promise<void> | null = null;
  private toastTimer: number = -1;
  private envTimer: number = -1;

  /** 幂等初始化：加载设置/规则/设备/场景/日志，首次启动会播种 */
  async init(context: common.UIAbilityContext): Promise<void> {
    if (this.initialized) {
      return;
    }
    if (this.initPromise !== null) {
      await this.initPromise;
      return;
    }
    this.initPromise = this.doInit(context);
    try {
      await this.initPromise;
    } finally {
      this.initPromise = null;
    }
  }

  private async doInit(context: common.UIAbilityContext): Promise<void> {
    this.loading = true;
    try {
      const dbOk: boolean = await this.repo.init(context);
      await this.repo.seedIfNeeded();

      const loaded: AppSettings = await this.repo.loadSettings();
      this.themeMode = loaded.themeMode === 'light' ? 'light' : 'dark';
      this.rules = await this.repo.loadRules();
      this.devices = await this.repo.loadDeviceStates();
      if (this.devices.length === 0) {
        this.devices = SeedData.devices();
      }
      this.scenarios = await this.repo.loadScenarios();
      if (this.scenarios.length === 0) {
        this.scenarios = SeedData.scenarios();
      }
      this.logs = await this.repo.loadLogs(LOG_KEEP);
      this.env = loaded.lastEnv.clone();
      this.activeScenarioId = loaded.lastScenarioId;

      if (!dbOk || this.repo.isMemoryMode()) {
        this.dbError = this.repo.lastError.length > 0 ? this.repo.lastError :
          '数据库不可用，已切换为内存模式（重启后数据不保留）';
      }

      // 启动次数 +1 并落盘（Preferences launch_count）
      const launchCount: number = loaded.launchCount + 1;
      this.settings = new AppSettings(this.themeMode, this.env.clone(), this.activeScenarioId,
        loaded.autoRun, launchCount, loaded.seedVersion, Date.now());
      await this.repo.saveSettings(this.settings);
    } catch (err) {
      // 初始化异常绝不外抛：回退到内置种子数据，页面仍可渲染
      this.dbError = '初始化异常，已使用内置默认数据';
      this.rules = SeedData.rules();
      this.devices = SeedData.devices();
      this.scenarios = SeedData.scenarios();
      this.logs = [];
      this.env = EnvMetrics.safeDefault();
    } finally {
      this.loading = false;
      this.initialized = true;
    }
  }

  // ===== 环境 =====

  /** 更新单个环境指标（钳制到合法范围），并 300ms 防抖持久化 */
  setMetric(metric: MetricType, value: number): void {
    const clamped: number = EnvSpec.clamp(metric, value);
    const next: EnvMetrics = this.env.clone();
    next.setValue(metric, clamped);
    next.updatedAt = Date.now();
    this.env = next;
    this.scheduleEnvPersist();
  }

  private scheduleEnvPersist(): void {
    if (this.envTimer >= 0) {
      clearTimeout(this.envTimer);
    }
    this.envTimer = setTimeout(() => {
      this.envTimer = -1;
      this.settings = this.buildSettings(this.env);
      this.repo.saveSettings(this.settings);
    }, ENV_PERSIST_DEBOUNCE_MS);
  }

  // ===== 设备 =====

  /** 手动控制设备：克隆→mutate→整体替换数组（V2 才能刷新）→落库 */
  refreshDevice(id: string, mutate: (d: DeviceState) => void): void {
    const list: DeviceState[] = [];
    let target: DeviceState | null = null;
    for (let i = 0; i < this.devices.length; i++) {
      const copy: DeviceState = this.devices[i].clone();
      if (copy.id === id) {
        target = copy;
      }
      list.push(copy);
    }
    if (target === null) {
      this.showToast('设备不存在：' + id);
      return;
    }
    mutate(target);
    target.updatedAt = Date.now();
    this.devices = list;
    this.repo.saveDeviceStates(list);
  }

  getDevice(id: string): DeviceState | null {
    for (let i = 0; i < this.devices.length; i++) {
      if (this.devices[i].id === id) {
        return this.devices[i];
      }
    }
    return null;
  }

  getRule(id: string): Rule | null {
    for (let i = 0; i < this.rules.length; i++) {
      if (this.rules[i].id === id) {
        return this.rules[i];
      }
    }
    return null;
  }

  /** 新建规则默认草稿（编辑器用；名称留空由用户输入并触发校验） */
  createDraftRule(): Rule {
    const now: number = Date.now();
    const conditions: Comparator[] = [new Comparator(MetricType.TEMPERATURE, CompareOp.GTE, 26)];
    const actions: RuleAction[] = [new RuleAction(SeedData.DEV_LIGHT, DeviceProperty.POWER, 'true')];
    return new Rule('rule_' + now.toString(), '', true, 5, MatchMode.ALL, conditions, actions,
      now, now, 0, 0);
  }

  // ===== 联动执行 =====

  /**
   * 执行一次联动：
   * - 可选场景：先把环境切到场景快照；
   * - 引擎纯函数计算 ExecutionPlan；
   * - 更新设备、规则触发计数、写执行日志，并整体落库（事务）。
   */
  async runLinkage(scenario?: Scenario): Promise<ExecutionPlan> {
    if (this.running) {
      const current: ExecutionPlan | null = this.lastPlan;
      return current !== null ? current : emptyExecutionPlan(Date.now());
    }
    this.running = true;
    try {
      if (scenario !== undefined) {
        const scenarioEnv: EnvMetrics = scenario.env.clone();
        scenarioEnv.updatedAt = Date.now();
        this.env = scenarioEnv;
        this.activeScenarioId = scenario.id;
      }
      const snapshot: EnvMetrics = this.env.clone();
      snapshot.updatedAt = Date.now();
      const plan: ExecutionPlan = RuleEngine.execute(this.rules, snapshot, this.devices);
      const now: number = Date.now();

      // 1) 命中规则触发计数 +1（落库）
      const nextRules: Rule[] = [];
      const triggeredRules: Rule[] = [];
      for (let i = 0; i < this.rules.length; i++) {
        const rule: Rule = this.rules[i];
        let matched: boolean = false;
        for (let m = 0; m < plan.matched.length; m++) {
          if (plan.matched[m].ruleId === rule.id) {
            matched = true;
            break;
          }
        }
        if (matched) {
          const copy: Rule = rule.clone();
          copy.triggerCount = copy.triggerCount + 1;
          copy.lastTriggeredAt = now;
          nextRules.push(copy);
          triggeredRules.push(copy);
        } else {
          nextRules.push(rule);
        }
      }
      this.rules = nextRules;

      // 2) 设备最终状态
      this.devices = plan.devices;

      // 3) 写执行日志（内存 + RDB）
      const matchedIds: string[] = [];
      const matchedNames: string[] = [];
      for (let i = 0; i < plan.matched.length; i++) {
        matchedIds.push(plan.matched[i].ruleId);
        matchedNames.push(plan.matched[i].ruleName);
      }
      const source: string = scenario !== undefined ? 'SCENARIO:' + scenario.id : 'MANUAL';
      const scenarioName: string = scenario !== undefined ? scenario.name : '手动联动';
      const log: TriggerLog = new TriggerLog('log_' + now.toString(), now, source, scenarioName,
        snapshot, matchedIds, matchedNames, plan.actions, plan.changes, plan.conflicts,
        plan.matched.length);
      const nextLogs: TriggerLog[] = [];
      nextLogs.push(log);
      for (let i = 0; i < this.logs.length && nextLogs.length < LOG_KEEP; i++) {
        nextLogs.push(this.logs[i]);
      }
      this.logs = nextLogs;

      // 4) 设置落盘（最近环境/场景/保存时间）
      this.settings = this.buildSettings(snapshot);
      this.lastPlan = plan;
      await this.repo.saveLinkage(this.devices, log, triggeredRules);
      await this.repo.saveSettings(this.settings);

      let msg: string = '联动完成：命中 ' + plan.matched.length.toString() + ' 条规则 · ' +
        plan.changes.length.toString() + ' 项设备变化';
      if (plan.conflicts.length > 0) {
        msg = msg + ' · 冲突 ' + plan.conflicts.length.toString() + ' 处';
      }
      this.showToast(msg);
      return plan;
    } catch (err) {
      // 引擎/落库异常不崩：返回安全空计划，保留当前状态
      const fallback: ExecutionPlan = emptyExecutionPlan(Date.now());
      this.lastPlan = fallback;
      this.showToast('联动执行异常，已保留当前状态');
      return fallback;
    } finally {
      this.running = false;
    }
  }

  // ===== 规则 =====

  /** 保存（新建/编辑）规则：normalize → validate → 冲突预检 warning → 落库 */
  async saveRule(rule: Rule): Promise<ValidationResult> {
    const normalized: Rule = RuleValidator.normalize(rule);
    const result: ValidationResult = RuleValidator.validate(normalized, this.devices);
    const warnings: string[] = RuleValidator.precheck(normalized, this.rules, this.devices);
    for (let i = 0; i < warnings.length; i++) {
      result.addWarning(warnings[i]);
    }
    if (!result.ok) {
      return result;
    }

    const now: number = Date.now();
    if (normalized.createdAt <= 0) {
      normalized.createdAt = now;
    }
    normalized.updatedAt = now;
    // 编辑已有规则时保留历史触发统计
    for (let i = 0; i < this.rules.length; i++) {
      if (this.rules[i].id === normalized.id) {
        if (normalized.triggerCount === 0) {
          normalized.triggerCount = this.rules[i].triggerCount;
          normalized.lastTriggeredAt = this.rules[i].lastTriggeredAt;
        }
        break;
      }
    }

    const nextRules: Rule[] = [];
    let replaced: boolean = false;
    for (let i = 0; i < this.rules.length; i++) {
      if (this.rules[i].id === normalized.id) {
        nextRules.push(normalized);
        replaced = true;
      } else {
        nextRules.push(this.rules[i]);
      }
    }
    if (!replaced) {
      nextRules.push(normalized);
    }
    this.rules = nextRules;
    await this.repo.upsertRule(normalized);
    this.showToast('规则已保存');
    return result;
  }

  validateRule(rule: Rule): ValidationResult {
    return RuleValidator.validate(rule, this.devices);
  }

  precheckRule(rule: Rule): string[] {
    return RuleValidator.precheck(rule, this.rules, this.devices);
  }

  async deleteRule(id: string): Promise<void> {
    const nextRules: Rule[] = [];
    for (let i = 0; i < this.rules.length; i++) {
      if (this.rules[i].id !== id) {
        nextRules.push(this.rules[i]);
      }
    }
    this.rules = nextRules;
    await this.repo.deleteRule(id);
    this.showToast('规则已删除');
  }

  /** 启停规则（同步接口：先刷新 UI，再异步落库） */
  toggleRule(id: string, enabled: boolean): void {
    const nextRules: Rule[] = [];
    let target: Rule | null = null;
    for (let i = 0; i < this.rules.length; i++) {
      const rule: Rule = this.rules[i];
      if (rule.id === id) {
        const copy: Rule = rule.clone();
        copy.enabled = enabled;
        copy.updatedAt = Date.now();
        nextRules.push(copy);
        target = copy;
      } else {
        nextRules.push(rule);
      }
    }
    this.rules = nextRules;
    if (target !== null) {
      this.repo.upsertRule(target);
      this.showToast(enabled ? '规则已启用' : '规则已停用');
    }
  }

  // ===== 场景 =====

  /** 载入场景：仅切换环境与 activeScenarioId（不执行、不写日志） */
  async loadScenario(s: Scenario): Promise<void> {
    const env: EnvMetrics = s.env.clone();
    env.updatedAt = Date.now();
    this.env = env;
    this.activeScenarioId = s.id;
    this.settings = this.buildSettings(env);
    await this.repo.saveSettings(this.settings);
  }

  /** 当前环境保存为自定义场景（最多 8 个；重名/超限返回 false） */
  async saveCurrentAsScenario(name: string): Promise<boolean> {
    const trimmed: string = name.trim();
    if (trimmed.length === 0) {
      this.showToast('场景名称不能为空');
      return false;
    }
    let customCount: number = 0;
    for (let i = 0; i < this.scenarios.length; i++) {
      const s: Scenario = this.scenarios[i];
      if (!s.isPreset) {
        customCount = customCount + 1;
      }
      if (s.name === trimmed) {
        this.showToast('场景名称已存在：' + trimmed);
        return false;
      }
    }
    if (customCount >= CUSTOM_SCENARIO_MAX) {
      this.showToast('自定义场景最多 ' + CUSTOM_SCENARIO_MAX.toString() + ' 个');
      return false;
    }
    const now: number = Date.now();
    const scenario: Scenario = new Scenario('scn_custom_' + now.toString(), trimmed,
      '基于当前模拟环境保存的自定义场景', 'spark', this.env.clone(), false, now);
    const nextScenarios: Scenario[] = [];
    for (let i = 0; i < this.scenarios.length; i++) {
      nextScenarios.push(this.scenarios[i]);
    }
    nextScenarios.push(scenario);
    this.scenarios = nextScenarios;
    await this.repo.saveScenario(scenario);
    this.showToast('已保存场景：' + trimmed);
    return true;
  }

  // ===== 日志 =====

  async clearLogs(): Promise<void> {
    this.logs = [];
    await this.repo.clearLogs();
    this.showToast('执行日志已清空');
  }

  // ===== 重置 =====

  async resetAll(): Promise<void> {
    this.loading = true;
    try {
      await this.repo.resetAll();
      await this.repo.seedIfNeeded();
      this.rules = await this.repo.loadRules();
      this.devices = await this.repo.loadDeviceStates();
      this.scenarios = await this.repo.loadScenarios();
      this.logs = [];
      this.lastPlan = null;
      this.activeScenarioId = '';
      this.env = EnvMetrics.safeDefault();
      const loaded: AppSettings = await this.repo.loadSettings();
      this.settings = new AppSettings(this.themeMode, this.env.clone(), '', loaded.autoRun,
        loaded.launchCount, loaded.seedVersion, Date.now());
      await this.repo.saveSettings(this.settings);
      this.showToast('已恢复默认数据');
    } catch (err) {
      this.showToast('重置失败，请稍后重试');
    } finally {
      this.loading = false;
    }
  }

  // ===== 主题 / Toast / 统计 =====

  toggleTheme(): void {
    this.themeMode = this.themeMode === 'light' ? 'dark' : 'light';
    this.settings = this.buildSettings(this.env);
    this.repo.saveSettings(this.settings);
    this.showToast(this.themeMode === 'light' ? '已切换为浅色主题' : '已切换为深色主题');
  }

  /** 显示 Toast，2s 后自动清空（toastMessage 空串=不显示） */
  showToast(msg: string): void {
    this.toastMessage = msg;
    if (this.toastTimer >= 0) {
      clearTimeout(this.toastTimer);
    }
    this.toastTimer = setTimeout(() => {
      this.toastMessage = '';
      this.toastTimer = -1;
    }, TOAST_MS);
  }

  stats(): AppStats {
    let enabledRuleCount: number = 0;
    for (let i = 0; i < this.rules.length; i++) {
      if (this.rules[i].enabled) {
        enabledRuleCount = enabledRuleCount + 1;
      }
    }
    const result: AppStats = {
      ruleCount: this.rules.length,
      enabledRuleCount: enabledRuleCount,
      logCount: this.logs.length,
      scenarioCount: this.scenarios.length,
      launchCount: this.settings.launchCount
    };
    return result;
  }

  // ===== 内部工具 =====

  private buildSettings(env: EnvMetrics): AppSettings {
    return new AppSettings(this.themeMode, env.clone(), this.activeScenarioId,
      this.settings.autoRun, this.settings.launchCount, this.settings.seedVersion, Date.now());
  }
}

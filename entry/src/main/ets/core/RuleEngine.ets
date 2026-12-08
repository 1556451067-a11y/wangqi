/**
 * 规则引擎（SPEC §5）
 *
 * 设计原则：
 * 1. 纯函数：输入 rules / env / devices 快照，输出 ExecutionPlan；内部不读写 RDB、不访问单例、不 import UI。
 * 2. 稳定排序：priority 降序 → createdAt 升序 → id 升序。先执行者即"先写者"，因此冲突裁决天然是"先写者胜"。
 * 3. 冲突裁决：同一 deviceId+property 被多条规则写入时：
 *    - 目标值与已写入值不同 → 生成 Conflict（winner=先写者），后写动作 overridden=true、不改变最终值；
 *    - 目标值与已写入值相同 → 不构成冲突，overridden=false，note 标注「与已执行动作一致」。
 *    DeviceChange 只反映最终生效值。
 * 4. 动作值钳制：亮度/开合度 0-100、目标温度 16-30、色温 2700-6500、档位 1-3；POWER 仅 true/false；
 *    AC_MODE 仅 COOL/DRY/FAN/AUTO；无法归一化的值跳过并写入 skipped（不崩溃）。
 */
import { AcMode, DeviceProperty, DeviceState, DeviceType, propertiesOf } from '../model/Device';
import { EnvMetrics, MetricType } from '../model/Env';
import {
  ActionStep,
  Comparator,
  CompareOp,
  ConditionEval,
  Conflict,
  DeviceChange,
  ExecutionPlan,
  MatchMode,
  MatchedRule,
  Rule,
  RuleAction
} from '../model/Rule';
import { Fmt } from '../common/Formatters';

/** 内部用：已写入属性记录（用于冲突裁决） */
class WrittenAction {
  ruleId: string = '';
  ruleName: string = '';
  priority: number = 0;
  value: string = '';
  order: number = 0;
}

/** 内部用：候选规则 + 条件判定明细（排序时需要成对移动） */
class CandidateRule {
  rule: Rule;
  evals: ConditionEval[];

  constructor(rule: Rule, evals: ConditionEval[]) {
    this.rule = rule;
    this.evals = evals;
  }
}

export class RuleEngine {
  /** 读取环境指标；缺字段按 SPEC 1.2 的安全默认值兜底（22℃/50%/300lx/30） */
  static metricValue(env: EnvMetrics, metric: MetricType): number {
    const v: number = env.valueOf(metric);
    if (isNaN(v)) {
      if (metric === MetricType.HUMIDITY) {
        return 50;
      }
      if (metric === MetricType.LUX) {
        return 300;
      }
      if (metric === MetricType.PM25) {
        return 30;
      }
      return 22;
    }
    return v;
  }

  /** 环境快照是否含缺失/非法字段 */
  static envHasMissingField(env: EnvMetrics): boolean {
    return isNaN(env.temperature) || isNaN(env.humidity) || isNaN(env.lux) || isNaN(env.pm25);
  }

  /** 环境快照兜底：逐字段回退安全默认值，返回新对象 */
  static sanitizeEnv(env: EnvMetrics): EnvMetrics {
    const safe: EnvMetrics = EnvMetrics.safeDefault();
    safe.temperature = isNaN(env.temperature) ? 22 : env.temperature;
    safe.humidity = isNaN(env.humidity) ? 50 : env.humidity;
    safe.lux = isNaN(env.lux) ? 300 : env.lux;
    safe.pm25 = isNaN(env.pm25) ? 30 : env.pm25;
    safe.updatedAt = env.updatedAt;
    return safe;
  }

  /** 单条件判定：≥/≤ 在等于阈值时视为满足；EQ 用 1e-6 容差 */
  static evaluateComparator(c: Comparator, env: EnvMetrics): boolean {
    const actual: number = RuleEngine.metricValue(env, c.metric);
    if (c.op === CompareOp.GTE) {
      return actual >= c.value;
    }
    if (c.op === CompareOp.GT) {
      return actual > c.value;
    }
    if (c.op === CompareOp.LTE) {
      return actual <= c.value;
    }
    if (c.op === CompareOp.LT) {
      return actual < c.value;
    }
    return Math.abs(actual - c.value) < 1e-6;
  }

  /** 逐条件判定明细（用于轨迹展示） */
  static evaluateConditions(rule: Rule, env: EnvMetrics): ConditionEval[] {
    const list: ConditionEval[] = [];
    for (let i = 0; i < rule.conditions.length; i++) {
      const c: Comparator = rule.conditions[i];
      const actual: number = RuleEngine.metricValue(env, c.metric);
      list.push(new ConditionEval(c.metric, c.op, c.value, actual,
        RuleEngine.evaluateComparator(c, env)));
    }
    return list;
  }

  /** ALL：全部满足；ANY：任一满足；空条件视为未通过（并由校验阻止保存） */
  static evaluateMatch(rule: Rule, evals: ConditionEval[]): boolean {
    if (rule.conditions.length === 0) {
      return false;
    }
    if (rule.matchMode === MatchMode.ANY) {
      for (let i = 0; i < evals.length; i++) {
        if (evals[i].satisfied) {
          return true;
        }
      }
      return false;
    }
    for (let i = 0; i < evals.length; i++) {
      if (!evals[i].satisfied) {
        return false;
      }
    }
    return true;
  }

  /**
   * SPEC §5 命名：matchRule(rule, env) 返回每个条件的判定明细。
   * 需要"是否命中"布尔值时用 isMatched(rule, env)（场景页预览用）。
   */
  static matchRule(rule: Rule, env: EnvMetrics): ConditionEval[] {
    return RuleEngine.evaluateConditions(rule, env);
  }

  /** 是否命中（只判定不执行，场景页命中预览用） */
  static isMatched(rule: Rule, env: EnvMetrics): boolean {
    const evals: ConditionEval[] = RuleEngine.evaluateConditions(rule, env);
    return RuleEngine.evaluateMatch(rule, evals);
  }

  /** 按设备类型判断属性是否可写（SPEC 4.1） */
  static isPropertyCompatible(type: DeviceType, property: DeviceProperty): boolean {
    const list: DeviceProperty[] = propertiesOf(type);
    for (let i = 0; i < list.length; i++) {
      if (list[i] === property) {
        return true;
      }
    }
    return false;
  }

  /**
   * 动作值归一化 + 钳制。
   * 返回 null 表示"非法值"，调用方应跳过该动作并写入 skipped。
   */
  static normalizeActionValue(property: DeviceProperty, raw: string): string | null {
    const text: string = raw.trim();
    if (property === DeviceProperty.POWER) {
      const lower: string = text.toLowerCase();
      if (lower === 'true') {
        return 'true';
      }
      if (lower === 'false') {
        return 'false';
      }
      return null;
    }
    if (property === DeviceProperty.AC_MODE) {
      const upper: string = text.toUpperCase();
      if (upper === AcMode.COOL || upper === AcMode.DRY || upper === AcMode.FAN ||
        upper === AcMode.AUTO) {
        return upper;
      }
      return null;
    }
    if (text.length === 0) {
      return null;
    }
    const n: number = Number(text);
    if (isNaN(n) || !Number.isFinite(n)) {
      return null;
    }
    if (property === DeviceProperty.BRIGHTNESS || property === DeviceProperty.OPEN_PERCENT) {
      return RuleEngine.clampInt(n, 0, 100).toString();
    }
    if (property === DeviceProperty.TARGET_TEMP) {
      return (Math.round(RuleEngine.clampNumber(n, 16, 30) * 10) / 10).toString();
    }
    if (property === DeviceProperty.COLOR_TEMP) {
      return RuleEngine.clampInt(n, 2700, 6500).toString();
    }
    if (property === DeviceProperty.LEVEL) {
      return RuleEngine.clampInt(n, 1, 3).toString();
    }
    return null;
  }

  private static clampNumber(value: number, low: number, high: number): number {
    if (value < low) {
      return low;
    }
    if (value > high) {
      return high;
    }
    return value;
  }

  private static clampInt(value: number, low: number, high: number): number {
    return Math.round(RuleEngine.clampNumber(value, low, high));
  }

  private static findDevice(list: DeviceState[], id: string): DeviceState | null {
    for (let i = 0; i < list.length; i++) {
      if (list[i].id === id) {
        return list[i];
      }
    }
    return null;
  }

  /** 稳定排序：priority DESC → createdAt ASC → id ASC（显式比较，避免依赖底层排序稳定性） */
  private static compareCandidate(a: CandidateRule, b: CandidateRule): number {
    if (a.rule.priority !== b.rule.priority) {
      return b.rule.priority - a.rule.priority;
    }
    if (a.rule.createdAt !== b.rule.createdAt) {
      return a.rule.createdAt < b.rule.createdAt ? -1 : 1;
    }
    if (a.rule.id !== b.rule.id) {
      return a.rule.id < b.rule.id ? -1 : 1;
    }
    return 0;
  }

  /**
   * 执行一次联动（纯函数）。
   * @param rules 全部规则（内部过滤 enabled 并判定条件）
   * @param env 环境快照（联动开始时冻结）
   * @param devices 设备快照（内部深拷贝，不修改入参）
   */
  static execute(rules: Rule[], env: EnvMetrics, devices: DeviceState[]): ExecutionPlan {
    const startedAt: number = Date.now();
    const plan: ExecutionPlan = new ExecutionPlan();
    plan.startedAt = startedAt;

    const safeEnv: EnvMetrics = RuleEngine.sanitizeEnv(env);
    if (RuleEngine.envHasMissingField(env)) {
      plan.skipped.push('环境快照缺字段，已按安全默认值（22℃/50%/300lx/30）计算');
    }

    // 1. 深拷贝设备，保证引擎不修改调用方数据
    const work: DeviceState[] = [];
    for (let i = 0; i < devices.length; i++) {
      work.push(devices[i].clone());
    }

    // 2. 命中候选：enabled 且条件通过
    const candidates: CandidateRule[] = [];
    for (let i = 0; i < rules.length; i++) {
      const rule: Rule = rules[i];
      if (!rule.enabled) {
        continue;
      }
      const evals: ConditionEval[] = RuleEngine.evaluateConditions(rule, safeEnv);
      if (RuleEngine.evaluateMatch(rule, evals)) {
        candidates.push(new CandidateRule(rule, evals));
      }
    }

    // 3. 稳定排序（先执行 = 优先级高/创建早/ID 小）
    candidates.sort(RuleEngine.compareCandidate);

    for (let i = 0; i < candidates.length; i++) {
      const rule: Rule = candidates[i].rule;
      plan.matched.push(new MatchedRule(rule.id, rule.name, rule.priority, i + 1,
        candidates[i].evals));
    }

    // 4. 逐规则逐动作执行
    const written: Map<string, WrittenAction> = new Map<string, WrittenAction>();
    const conflictIndex: Map<string, number> = new Map<string, number>();
    let stepOrder: number = 0;

    for (let i = 0; i < candidates.length; i++) {
      const rule: Rule = candidates[i].rule;
      for (let a = 0; a < rule.actions.length; a++) {
        const action: RuleAction = rule.actions[a];
        const device: DeviceState | null = RuleEngine.findDevice(work, action.deviceId);
        if (device === null) {
          plan.skipped.push('未知设备「' + action.deviceId + '」（规则「' + rule.name + '」）');
          continue;
        }
        if (!RuleEngine.isPropertyCompatible(device.type, action.property)) {
          plan.skipped.push('设备「' + device.name + '」不支持属性「' +
            Fmt.propertyLabel(action.property) + '」（规则「' + rule.name + '」）');
          continue;
        }
        const normalized: string | null = RuleEngine.normalizeActionValue(action.property,
          action.value);
        if (normalized === null) {
          plan.skipped.push('非法动作值「' + Fmt.propertyLabel(action.property) + ' = ' +
            action.value + '」（规则「' + rule.name + '」）');
          continue;
        }

        stepOrder = stepOrder + 1;
        const fromValue: string = device.readProperty(action.property);
        const fromText: string = Fmt.propertyValueText(action.property, fromValue);
        const toText: string = Fmt.propertyValueText(action.property, normalized);
        const key: string = action.deviceId + ':' + action.property;

        const step: ActionStep = new ActionStep();
        step.order = stepOrder;
        step.ruleId = rule.id;
        step.ruleName = rule.name;
        step.deviceId = device.id;
        step.deviceName = device.name;
        step.property = action.property;
        step.fromText = fromText;
        step.toText = toText;

        const existing: WrittenAction | undefined = written.get(key);
        if (existing !== undefined && existing.value === normalized) {
          // 同属性被重复写入但目标值一致：不算冲突，也不产生设备变化
          step.overridden = false;
          step.note = '与已执行动作「' + existing.ruleName + '」一致';
          plan.actions.push(step);
        } else if (existing !== undefined) {
          if (existing.value !== normalized) {
            // 目标值不同：真正冲突，后写被覆盖、不改变最终值
            step.overridden = true;
            step.note = '被『' + existing.ruleName + '』(P' + existing.priority + ') 覆盖';
            plan.actions.push(step);

            const idx: number | undefined = conflictIndex.get(key);
            if (idx !== undefined) {
              const old: Conflict = plan.conflicts[idx];
              old.loserRuleIds.push(rule.id);
              old.loserRuleNames.push(rule.name);
            } else {
              const conflict: Conflict = new Conflict();
              conflict.deviceId = device.id;
              conflict.deviceName = device.name;
              conflict.property = action.property;
              conflict.winnerRuleId = existing.ruleId;
              conflict.winnerRuleName = existing.ruleName;
              conflict.loserRuleIds.push(rule.id);
              conflict.loserRuleNames.push(rule.name);
              conflict.values = Fmt.propertyLabel(action.property) + ' ' + toText + ' → ' +
                Fmt.propertyValueText(action.property, existing.value);
              if (existing.priority === rule.priority) {
                conflict.reason = '优先级相同，按创建时间较早的规则优先';
              } else {
                conflict.reason = '优先级更高者先执行，『' + existing.ruleName + '』(P' +
                  existing.priority + ') 胜出';
              }
              plan.conflicts.push(conflict);
              conflictIndex.set(key, plan.conflicts.length - 1);
            }
          } else {
            // 目标值与已执行动作一致：不是冲突，仅记录"一致"说明
            step.overridden = false;
            step.note = '与已执行动作一致';
            plan.actions.push(step);
          }
        } else {
          // 首次写入：立即生效
          device.writeProperty(action.property, normalized);
          device.updatedAt = startedAt;
          step.overridden = false;
          step.note = fromText === toText ? '值未变化' : '';
          plan.actions.push(step);

          if (fromText !== toText) {
            const change: DeviceChange = new DeviceChange();
            change.deviceId = device.id;
            change.deviceName = device.name;
            change.property = action.property;
            change.fromText = fromText;
            change.toText = toText;
            plan.changes.push(change);
          }

          const record: WrittenAction = new WrittenAction();
          record.ruleId = rule.id;
          record.ruleName = rule.name;
          record.priority = rule.priority;
          record.value = normalized;
          record.order = stepOrder;
          written.set(key, record);
        }
      }
    }

    plan.devices = work;
    plan.durationMs = Date.now() - startedAt;
    return plan;
  }
}

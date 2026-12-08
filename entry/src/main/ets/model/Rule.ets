/** 规则模型、条件/动作与执行结果模型 */
import { DeviceProperty, parseDeviceProperty } from './Device';
import { MetricType, parseMetric } from './Env';

export enum MatchMode {
  ALL = 'ALL',
  ANY = 'ANY'
}

export enum CompareOp {
  GTE = 'GTE',
  GT = 'GT',
  LTE = 'LTE',
  LT = 'LT',
  EQ = 'EQ'
}

export function parseMatchMode(s: string): MatchMode {
  return s === 'ANY' ? MatchMode.ANY : MatchMode.ALL;
}

export function parseCompareOp(s: string): CompareOp {
  if (s === 'GT') {
    return CompareOp.GT;
  }
  if (s === 'LTE') {
    return CompareOp.LTE;
  }
  if (s === 'LT') {
    return CompareOp.LT;
  }
  if (s === 'EQ') {
    return CompareOp.EQ;
  }
  return CompareOp.GTE;
}

export function opSymbol(op: CompareOp): string {
  if (op === CompareOp.GT) {
    return '>';
  }
  if (op === CompareOp.LTE) {
    return '≤';
  }
  if (op === CompareOp.LT) {
    return '<';
  }
  if (op === CompareOp.EQ) {
    return '=';
  }
  return '≥';
}

/** 单个触发条件 */
export class Comparator {
  metric: MetricType;
  op: CompareOp;
  value: number;

  constructor(metric: MetricType = MetricType.TEMPERATURE, op: CompareOp = CompareOp.GTE,
    value: number = 0) {
    this.metric = metric;
    this.op = op;
    this.value = value;
  }

  clone(): Comparator {
    return new Comparator(this.metric, this.op, this.value);
  }
}

/** 单个执行动作，value 统一为字符串，写入前经钳制/校验 */
export class RuleAction {
  deviceId: string;
  property: DeviceProperty;
  value: string;

  constructor(deviceId: string = '', property: DeviceProperty = DeviceProperty.POWER,
    value: string = 'true') {
    this.deviceId = deviceId;
    this.property = property;
    this.value = value;
  }

  clone(): RuleAction {
    return new RuleAction(this.deviceId, this.property, this.value);
  }
}

interface ComparatorJson {
  metric: string;
  op: string;
  value: number;
}

interface RuleActionJson {
  deviceId: string;
  property: string;
  value: string;
}

interface RuleJson {
  id: string;
  name: string;
  enabled: boolean;
  priority: number;
  matchMode: string;
  conditions: ComparatorJson[];
  actions: RuleActionJson[];
  createdAt: number;
  updatedAt: number;
  lastTriggeredAt: number;
  triggerCount: number;
}

/** 自动化规则（可持久化） */
export class Rule {
  id: string;
  name: string;
  enabled: boolean;
  priority: number;
  matchMode: MatchMode;
  conditions: Comparator[];
  actions: RuleAction[];
  createdAt: number;
  updatedAt: number;
  lastTriggeredAt: number;
  triggerCount: number;

  constructor(id: string = '', name: string = '', enabled: boolean = true, priority: number = 5,
    matchMode: MatchMode = MatchMode.ALL, conditions: Comparator[] = [], actions: RuleAction[] = [],
    createdAt: number = 0, updatedAt: number = 0, lastTriggeredAt: number = 0,
    triggerCount: number = 0) {
    this.id = id;
    this.name = name;
    this.enabled = enabled;
    this.priority = priority;
    this.matchMode = matchMode;
    this.conditions = conditions;
    this.actions = actions;
    this.createdAt = createdAt;
    this.updatedAt = updatedAt;
    this.lastTriggeredAt = lastTriggeredAt;
    this.triggerCount = triggerCount;
  }

  clone(): Rule {
    const conds: Comparator[] = [];
    for (let i = 0; i < this.conditions.length; i++) {
      conds.push(this.conditions[i].clone());
    }
    const acts: RuleAction[] = [];
    for (let i = 0; i < this.actions.length; i++) {
      acts.push(this.actions[i].clone());
    }
    return new Rule(this.id, this.name, this.enabled, this.priority, this.matchMode, conds, acts,
      this.createdAt, this.updatedAt, this.lastTriggeredAt, this.triggerCount);
  }
}

export function ruleToJson(rule: Rule): string {
  const conds: ComparatorJson[] = [];
  for (let i = 0; i < rule.conditions.length; i++) {
    const c = rule.conditions[i];
    conds.push({ metric: c.metric, op: c.op, value: c.value });
  }
  const acts: RuleActionJson[] = [];
  for (let i = 0; i < rule.actions.length; i++) {
    const a = rule.actions[i];
    acts.push({ deviceId: a.deviceId, property: a.property, value: a.value });
  }
  const j: RuleJson = {
    id: rule.id, name: rule.name, enabled: rule.enabled, priority: rule.priority,
    matchMode: rule.matchMode, conditions: conds, actions: acts, createdAt: rule.createdAt,
    updatedAt: rule.updatedAt, lastTriggeredAt: rule.lastTriggeredAt, triggerCount: rule.triggerCount
  };
  return JSON.stringify(j);
}

export function ruleFromJson(s: string): Rule | null {
  try {
    const j = JSON.parse(s) as RuleJson;
    const conds: Comparator[] = [];
    for (let i = 0; i < j.conditions.length; i++) {
      const cj = j.conditions[i];
      conds.push(new Comparator(parseMetric(cj.metric), parseCompareOp(cj.op), Number(cj.value)));
    }
    const acts: RuleAction[] = [];
    for (let i = 0; i < j.actions.length; i++) {
      const aj = j.actions[i];
      acts.push(new RuleAction(aj.deviceId, parseDeviceProperty(aj.property), aj.value));
    }
    return new Rule(j.id, j.name, j.enabled === true, Number(j.priority), parseMatchMode(j.matchMode),
      conds, acts, Number(j.createdAt), Number(j.updatedAt), Number(j.lastTriggeredAt),
      Number(j.triggerCount));
  } catch (e) {
    return null;
  }
}

/** 单条件判定结果（用于轨迹展示） */
export class ConditionEval {
  metric: MetricType;
  op: CompareOp;
  expect: number;
  actual: number;
  satisfied: boolean;

  constructor(metric: MetricType = MetricType.TEMPERATURE, op: CompareOp = CompareOp.GTE,
    expect: number = 0, actual: number = 0, satisfied: boolean = false) {
    this.metric = metric;
    this.op = op;
    this.expect = expect;
    this.actual = actual;
    this.satisfied = satisfied;
  }
}

/** 命中规则（含执行顺序） */
export class MatchedRule {
  ruleId: string;
  ruleName: string;
  priority: number;
  order: number;
  conditions: ConditionEval[];

  constructor(ruleId: string = '', ruleName: string = '', priority: number = 0, order: number = 0,
    conditions: ConditionEval[] = []) {
    this.ruleId = ruleId;
    this.ruleName = ruleName;
    this.priority = priority;
    this.order = order;
    this.conditions = conditions;
  }
}

/** 执行动作步骤 */
export class ActionStep {
  order: number;
  ruleId: string;
  ruleName: string;
  deviceId: string;
  deviceName: string;
  property: DeviceProperty;
  fromText: string;
  toText: string;
  overridden: boolean;
  note: string;

  constructor() {
    this.order = 0;
    this.ruleId = '';
    this.ruleName = '';
    this.deviceId = '';
    this.deviceName = '';
    this.property = DeviceProperty.POWER;
    this.fromText = '';
    this.toText = '';
    this.overridden = false;
    this.note = '';
  }
}

/** 设备最终变化 */
export class DeviceChange {
  deviceId: string = '';
  deviceName: string = '';
  property: DeviceProperty = DeviceProperty.POWER;
  fromText: string = '';
  toText: string = '';
}

/** 冲突记录 */
export class Conflict {
  deviceId: string = '';
  deviceName: string = '';
  property: DeviceProperty = DeviceProperty.POWER;
  winnerRuleId: string = '';
  winnerRuleName: string = '';
  loserRuleIds: string[] = [];
  loserRuleNames: string[] = [];
  values: string = '';
  reason: string = '';
}

/** 一次联动执行的完整结果 */
export class ExecutionPlan {
  matched: MatchedRule[] = [];
  actions: ActionStep[] = [];
  changes: DeviceChange[] = [];
  conflicts: Conflict[] = [];
  skipped: string[] = [];
  startedAt: number = 0;
  durationMs: number = 0;
}

/** 规则校验结果 */
export class ValidationResult {
  ok: boolean = true;
  errors: string[] = [];
  warnings: string[] = [];

  addError(msg: string): void {
    this.ok = false;
    this.errors.push(msg);
  }

  addWarning(msg: string): void {
    this.warnings.push(msg);
  }
}



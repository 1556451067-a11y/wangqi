/** 规则模型、条件/动作与执行结果模型 */
import { DeviceProperty, DeviceState, parseDeviceProperty } from './Device';
import { EnvSpec, MetricType, parseMetric } from './Env';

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

  toJson(): string {
    const j: ComparatorJson = { metric: this.metric, op: this.op, value: this.value };
    return JSON.stringify(j);
  }

  static fromJson(s: string): Comparator | null {
    try {
      const j = JSON.parse(s) as ComparatorJson;
      return new Comparator(parseMetric(j.metric), parseCompareOp(j.op), Number(j.value));
    } catch (e) {
      return null;
    }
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

  toJson(): string {
    const j: RuleActionJson = { deviceId: this.deviceId, property: this.property, value: this.value };
    return JSON.stringify(j);
  }

  static fromJson(s: string): RuleAction | null {
    try {
      const j = JSON.parse(s) as RuleActionJson;
      return new RuleAction(j.deviceId, parseDeviceProperty(j.property), j.value);
    } catch (e) {
      return null;
    }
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

  toJson(): string {
    return ruleToJson(this);
  }

  static fromJson(s: string): Rule | null {
    return ruleFromJson(s);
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
  /** SPEC 4 约定字段：条件对象本身 */
  comparator: Comparator;
  /** SPEC 4 约定字段：自然语言描述，如「温度 ≥ 28.0℃」 */
  text: string;

  constructor(metric: MetricType = MetricType.TEMPERATURE, op: CompareOp = CompareOp.GTE,
    expect: number = 0, actual: number = 0, satisfied: boolean = false) {
    this.metric = metric;
    this.op = op;
    this.expect = expect;
    this.actual = actual;
    this.satisfied = satisfied;
    this.comparator = new Comparator(metric, op, expect);
    this.text = EnvSpec.label(metric) + ' ' + opSymbol(op) + ' ' + EnvSpec.format(metric, expect);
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
  /** 执行后的设备快照（纯增量扩展字段，便于 Store 一次性替换设备数组） */
  devices: DeviceState[] = [];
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

/** 空执行计划（降级/并发保护时返回，保证调用方永远拿到非空对象） */
export function emptyExecutionPlan(startedAt: number = 0): ExecutionPlan {
  const plan = new ExecutionPlan();
  plan.startedAt = startedAt;
  plan.durationMs = 0;
  return plan;
}

/** 条件数组 → JSON（Database 分列存储用，独立于整条规则） */
export function comparatorsToJson(list: Comparator[]): string {
  const arr: ComparatorJson[] = [];
  for (let i = 0; i < list.length; i++) {
    arr.push({ metric: list[i].metric, op: list[i].op, value: list[i].value });
  }
  return JSON.stringify(arr);
}

/** JSON → 条件数组（坏数据返回空数组，绝不抛异常） */
export function comparatorsFromJson(s: string): Comparator[] {
  const list: Comparator[] = [];
  try {
    const j = JSON.parse(s) as ComparatorJson[];
    for (let i = 0; i < j.length; i++) {
      const cj = j[i];
      list.push(new Comparator(parseMetric(cj.metric), parseCompareOp(cj.op), Number(cj.value)));
    }
  } catch (e) {
    return list;
  }
  return list;
}

/** 动作数组 → JSON */
export function actionsToJson(list: RuleAction[]): string {
  const arr: RuleActionJson[] = [];
  for (let i = 0; i < list.length; i++) {
    arr.push({ deviceId: list[i].deviceId, property: list[i].property, value: list[i].value });
  }
  return JSON.stringify(arr);
}

/** JSON → 动作数组（坏数据返回空数组） */
export function actionsFromJson(s: string): RuleAction[] {
  const list: RuleAction[] = [];
  try {
    const j = JSON.parse(s) as RuleActionJson[];
    for (let i = 0; i < j.length; i++) {
      const aj = j[i];
      list.push(new RuleAction(aj.deviceId, parseDeviceProperty(aj.property), aj.value));
    }
  } catch (e) {
    return list;
  }
  return list;
}

/** 由数据库分列字段重建规则（condition/action 分列存 JSON） */
export function ruleFromParts(id: string, name: string, enabled: boolean, priority: number,
  matchMode: string, conditionsJson: string, actionsJson: string, createdAt: number,
  updatedAt: number, lastTriggeredAt: number, triggerCount: number): Rule {
  return new Rule(id, name, enabled, priority, parseMatchMode(matchMode),
    comparatorsFromJson(conditionsJson), actionsFromJson(actionsJson), createdAt, updatedAt,
    lastTriggeredAt, triggerCount);
}

/** 规则条件列表 → JSON 列（Database 使用） */
export function ruleConditionsJson(rule: Rule): string {
  return comparatorsToJson(rule.conditions);
}

/** 规则动作列表 → JSON 列（Database 使用） */
export function ruleActionsJson(rule: Rule): string {
  return actionsToJson(rule.actions);
}



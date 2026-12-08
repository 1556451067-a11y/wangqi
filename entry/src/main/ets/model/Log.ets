/** 执行日志模型与序列化 */
import { DeviceProperty, parseDeviceProperty } from './Device';
import { EnvMetrics, envFromJson, envToJson } from './Env';
import { ActionStep, Conflict, DeviceChange } from './Rule';

export class TriggerLog {
  id: string;
  ts: number;
  source: string;
  scenarioName: string;
  env: EnvMetrics;
  matchedRuleIds: string[];
  matchedRuleNames: string[];
  actions: ActionStep[];
  changes: DeviceChange[];
  conflicts: Conflict[];
  triggerCount: number;

  constructor(id: string = '', ts: number = 0, source: string = 'MANUAL', scenarioName: string = '',
    env: EnvMetrics = EnvMetrics.safeDefault(), matchedRuleIds: string[] = [],
    matchedRuleNames: string[] = [], actions: ActionStep[] = [], changes: DeviceChange[] = [],
    conflicts: Conflict[] = [], triggerCount: number = 0) {
    this.id = id;
    this.ts = ts;
    this.source = source;
    this.scenarioName = scenarioName;
    this.env = env;
    this.matchedRuleIds = matchedRuleIds;
    this.matchedRuleNames = matchedRuleNames;
    this.actions = actions;
    this.changes = changes;
    this.conflicts = conflicts;
    this.triggerCount = triggerCount;
  }

  toJson(): string {
    return logToJson(this);
  }

  static fromJson(s: string): TriggerLog | null {
    return logFromJson(s);
  }
}

interface ActionStepJson {
  order: number;
  ruleId: string;
  ruleName: string;
  deviceId: string;
  deviceName: string;
  property: string;
  fromText: string;
  toText: string;
  overridden: boolean;
  note: string;
}

interface DeviceChangeJson {
  deviceId: string;
  deviceName: string;
  property: string;
  fromText: string;
  toText: string;
}

interface ConflictJson {
  deviceId: string;
  deviceName: string;
  property: string;
  winnerRuleId: string;
  winnerRuleName: string;
  loserRuleIds: string[];
  loserRuleNames: string[];
  values: string;
  reason: string;
}

interface LogJson {
  id: string;
  ts: number;
  source: string;
  scenarioName: string;
  env: string;
  matchedRuleIds: string[];
  matchedRuleNames: string[];
  actions: ActionStepJson[];
  changes: DeviceChangeJson[];
  conflicts: ConflictJson[];
  triggerCount: number;
}

export function actionToJson(a: ActionStep): ActionStepJson {
  const j: ActionStepJson = {
    order: a.order, ruleId: a.ruleId, ruleName: a.ruleName, deviceId: a.deviceId,
    deviceName: a.deviceName, property: a.property, fromText: a.fromText, toText: a.toText,
    overridden: a.overridden, note: a.note
  };
  return j;
}

export function actionFromJson(j: ActionStepJson): ActionStep {
  const a = new ActionStep();
  a.order = Number(j.order);
  a.ruleId = j.ruleId;
  a.ruleName = j.ruleName;
  a.deviceId = j.deviceId;
  a.deviceName = j.deviceName;
  a.property = parseDeviceProperty(j.property);
  a.fromText = j.fromText;
  a.toText = j.toText;
  a.overridden = j.overridden === true;
  a.note = j.note;
  return a;
}

export function changeFromJson(j: DeviceChangeJson): DeviceChange {
  const c = new DeviceChange();
  c.deviceId = j.deviceId;
  c.deviceName = j.deviceName;
  c.property = parseDeviceProperty(j.property);
  c.fromText = j.fromText;
  c.toText = j.toText;
  return c;
}

export function conflictFromJson(j: ConflictJson): Conflict {
  const c = new Conflict();
  c.deviceId = j.deviceId;
  c.deviceName = j.deviceName;
  c.property = parseDeviceProperty(j.property);
  c.winnerRuleId = j.winnerRuleId;
  c.winnerRuleName = j.winnerRuleName;
  c.loserRuleIds = j.loserRuleIds;
  c.loserRuleNames = j.loserRuleNames;
  c.values = j.values;
  c.reason = j.reason;
  return c;
}

export function logToJson(log: TriggerLog): string {
  const acts: ActionStepJson[] = [];
  for (let i = 0; i < log.actions.length; i++) {
    acts.push(actionToJson(log.actions[i]));
  }
  const chs: DeviceChangeJson[] = [];
  for (let i = 0; i < log.changes.length; i++) {
    const c = log.changes[i];
    const cj: DeviceChangeJson = {
      deviceId: c.deviceId, deviceName: c.deviceName, property: c.property,
      fromText: c.fromText, toText: c.toText
    };
    chs.push(cj);
  }
  const cfs: ConflictJson[] = [];
  for (let i = 0; i < log.conflicts.length; i++) {
    const c = log.conflicts[i];
    const cj: ConflictJson = {
      deviceId: c.deviceId, deviceName: c.deviceName, property: c.property,
      winnerRuleId: c.winnerRuleId, winnerRuleName: c.winnerRuleName,
      loserRuleIds: c.loserRuleIds, loserRuleNames: c.loserRuleNames,
      values: c.values, reason: c.reason
    };
    cfs.push(cj);
  }
  const j: LogJson = {
    id: log.id, ts: log.ts, source: log.source, scenarioName: log.scenarioName,
    env: envToJson(log.env), matchedRuleIds: log.matchedRuleIds,
    matchedRuleNames: log.matchedRuleNames, actions: acts, changes: chs, conflicts: cfs,
    triggerCount: log.triggerCount
  };
  return JSON.stringify(j);
}

export function logFromJson(s: string): TriggerLog | null {
  try {
    const j = JSON.parse(s) as LogJson;
    const env = envFromJson(j.env);
    if (env === null) {
      return null;
    }
    const acts: ActionStep[] = [];
    for (let i = 0; i < j.actions.length; i++) {
      acts.push(actionFromJson(j.actions[i]));
    }
    const chs: DeviceChange[] = [];
    for (let i = 0; i < j.changes.length; i++) {
      chs.push(changeFromJson(j.changes[i]));
    }
    const cfs: Conflict[] = [];
    for (let i = 0; i < j.conflicts.length; i++) {
      cfs.push(conflictFromJson(j.conflicts[i]));
    }
    return new TriggerLog(j.id, Number(j.ts), j.source, j.scenarioName, env, j.matchedRuleIds,
      j.matchedRuleNames, acts, chs, cfs, Number(j.triggerCount));
  } catch (e) {
    return null;
  }
}

/** 字符串数组 → JSON（Database 分列存储用） */
export function stringListToJson(list: string[]): string {
  return JSON.stringify(list);
}

/** JSON → 字符串数组（坏数据返回空数组） */
export function stringListFromJson(s: string): string[] {
  try {
    return JSON.parse(s) as string[];
  } catch (e) {
    return [];
  }
}

/** 动作步骤数组 → JSON */
export function actionListToJson(list: ActionStep[]): string {
  const arr: ActionStepJson[] = [];
  for (let i = 0; i < list.length; i++) {
    arr.push(actionToJson(list[i]));
  }
  return JSON.stringify(arr);
}

/** JSON → 动作步骤数组（坏数据返回空数组） */
export function actionListFromJson(s: string): ActionStep[] {
  const list: ActionStep[] = [];
  try {
    const j = JSON.parse(s) as ActionStepJson[];
    for (let i = 0; i < j.length; i++) {
      list.push(actionFromJson(j[i]));
    }
  } catch (e) {
    return list;
  }
  return list;
}

/** 设备变化数组 → JSON */
export function changeListToJson(list: DeviceChange[]): string {
  const arr: DeviceChangeJson[] = [];
  for (let i = 0; i < list.length; i++) {
    const c = list[i];
    const cj: DeviceChangeJson = {
      deviceId: c.deviceId, deviceName: c.deviceName, property: c.property,
      fromText: c.fromText, toText: c.toText
    };
    arr.push(cj);
  }
  return JSON.stringify(arr);
}

/** JSON → 设备变化数组（坏数据返回空数组） */
export function changeListFromJson(s: string): DeviceChange[] {
  const list: DeviceChange[] = [];
  try {
    const j = JSON.parse(s) as DeviceChangeJson[];
    for (let i = 0; i < j.length; i++) {
      list.push(changeFromJson(j[i]));
    }
  } catch (e) {
    return list;
  }
  return list;
}

/** 冲突数组 → JSON */
export function conflictListToJson(list: Conflict[]): string {
  const arr: ConflictJson[] = [];
  for (let i = 0; i < list.length; i++) {
    const c = list[i];
    const cj: ConflictJson = {
      deviceId: c.deviceId, deviceName: c.deviceName, property: c.property,
      winnerRuleId: c.winnerRuleId, winnerRuleName: c.winnerRuleName,
      loserRuleIds: c.loserRuleIds, loserRuleNames: c.loserRuleNames,
      values: c.values, reason: c.reason
    };
    arr.push(cj);
  }
  return JSON.stringify(arr);
}

/** JSON → 冲突数组（坏数据返回空数组） */
export function conflictListFromJson(s: string): Conflict[] {
  const list: Conflict[] = [];
  try {
    const j = JSON.parse(s) as ConflictJson[];
    for (let i = 0; i < j.length; i++) {
      list.push(conflictFromJson(j[i]));
    }
  } catch (e) {
    return list;
  }
  return list;
}

/** 由数据库分列字段重建执行日志（env 为 JSON，ruleId/规则名/动作/变化/冲突均为 JSON 列） */
export function logFromParts(id: string, ts: number, source: string, scenarioName: string,
  envJson: string, matchedIdsJson: string, matchedNamesJson: string, actionsJson: string,
  changesJson: string, conflictsJson: string, triggerCount: number): TriggerLog {
  const parsedEnv: EnvMetrics | null = envFromJson(envJson);
  const env: EnvMetrics = parsedEnv !== null ? parsedEnv : EnvMetrics.safeDefault();
  return new TriggerLog(id, ts, source, scenarioName, env, stringListFromJson(matchedIdsJson),
    stringListFromJson(matchedNamesJson), actionListFromJson(actionsJson),
    changeListFromJson(changesJson), conflictListFromJson(conflictsJson), triggerCount);
}

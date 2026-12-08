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

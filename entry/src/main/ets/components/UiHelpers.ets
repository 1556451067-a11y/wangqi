/** UI 层展示辅助：场景/日志/轨迹中需要把模型拼成文案或轻量转换，集中于此避免视图重复 */
import { Palette } from '../common/Theme';
import { Fmt } from '../common/Formatters';
import { DeviceProperty, DeviceState } from '../model/Device';
import { EnvMetrics, EnvSpec, MetricType } from '../model/Env';
import {
  ActionStep,
  ConditionEval,
  Conflict,
  DeviceChange,
  ExecutionPlan,
  MatchedRule,
  Rule,
  opSymbol
} from '../model/Rule';
import { TriggerLog } from '../model/Log';

/** 环境一行摘要：29.5℃ · 78% · 40lx · PM 35 */
export function envSummary(env: EnvMetrics): string {
  return EnvSpec.format(MetricType.TEMPERATURE, env.temperature) + ' · ' +
    EnvSpec.format(MetricType.HUMIDITY, env.humidity) + ' · ' +
    EnvSpec.format(MetricType.LUX, env.lux) + ' · PM ' +
    EnvSpec.format(MetricType.PM25, env.pm25);
}

/** 环境紧凑摘要（场景卡半宽场景用）：29.5℃ · 78% · 40lx · PM35 */
export function envCompact(env: EnvMetrics): string {
  return EnvSpec.format(MetricType.TEMPERATURE, env.temperature) + ' · ' +
    EnvSpec.format(MetricType.HUMIDITY, env.humidity) + ' · ' +
    EnvSpec.format(MetricType.LUX, env.lux) + ' · PM' +
    Math.round(env.pm25).toString();
}

/** 按 id 找设备名称（找不到返回原 id，引擎已保证设备存在时才有动作） */
export function deviceNameOf(devices: DeviceState[], id: string): string {
  for (let i = 0; i < devices.length; i++) {
    if (devices[i].id === id) {
      return devices[i].name;
    }
  }
  return id;
}

/** 规则动作摘要（带设备名）：空调 → 目标温度 24℃ · 空调 → 制冷 */
export function ruleActionSummary(rule: Rule, devices: DeviceState[]): string {
  let text = '';
  for (let i = 0; i < rule.actions.length; i++) {
    const a = rule.actions[i];
    if (i > 0) {
      text += ' · ';
    }
    text += deviceNameOf(devices, a.deviceId) + ' → ' + Fmt.propertyLabel(a.property) + ' ' +
      Fmt.propertyValueText(a.property, a.value);
  }
  return text.length > 0 ? text : '未设置动作';
}

/** 单条件判定文案（轨迹弹层用）：温度 ≥ 28℃（实际 29.5℃） */
export function conditionEvalText(e: ConditionEval): string {
  return EnvSpec.label(e.metric) + ' ' + opSymbol(e.op) + ' ' + EnvSpec.format(e.metric, e.expect) +
    '（实际 ' + EnvSpec.format(e.metric, e.actual) + '）';
}

/** 舒适度色键 → Palette 颜色 */
export function levelColor(palette: Palette, colorKey: string): string {
  if (colorKey === 'GOOD') {
    return palette.levelGood;
  }
  if (colorKey === 'FAIR') {
    return palette.levelFair;
  }
  if (colorKey === 'POOR') {
    return palette.levelPoor;
  }
  return palette.levelExcellent;
}

/** 规则是否涉及指定设备（规则中心按设备筛选） */
export function ruleMatchesDevice(rule: Rule, deviceId: string): boolean {
  if (deviceId.length === 0) {
    return true;
  }
  for (let i = 0; i < rule.actions.length; i++) {
    if (rule.actions[i].deviceId === deviceId) {
      return true;
    }
  }
  return false;
}

/** 日志 → ExecutionPlan：日志只归档了结果，条件明细不再保留（轨迹里展示为「已归档」） */
export function planFromLog(log: TriggerLog): ExecutionPlan {
  const plan = new ExecutionPlan();
  const matched: MatchedRule[] = [];
  for (let i = 0; i < log.matchedRuleIds.length; i++) {
    const name = i < log.matchedRuleNames.length ? log.matchedRuleNames[i] : log.matchedRuleIds[i];
    matched.push(new MatchedRule(log.matchedRuleIds[i], name, 0, i + 1, []));
  }
  plan.matched = matched;
  plan.actions = log.actions;
  plan.changes = log.changes;
  plan.conflicts = log.conflicts;
  plan.skipped = [];
  plan.startedAt = log.ts;
  plan.durationMs = 0;
  return plan;
}

/** 轨迹中的动作行文案：1. 高温降温 · 空调 · 目标温度 26℃ → 24℃ */
export function actionStepText(step: ActionStep): string {
  return step.deviceName + ' · ' + Fmt.propertyLabel(step.property) + ' ' + step.fromText + ' → ' +
    step.toText;
}

/** 冲突文案：空调 目标温度：高温降温(P8) 胜出 */
export function conflictSummary(c: Conflict): string {
  return c.deviceName + ' ' + Fmt.propertyLabel(c.property) + '：' + c.winnerRuleName + ' 胜出';
}

/** 设备变化摘要：空调 目标温度 → 24℃ */
export function changeText(c: DeviceChange): string {
  return c.deviceName + ' ' + Fmt.propertyLabel(c.property) + ' ' + c.fromText + ' → ' + c.toText;
}

/** 属性默认值文本（编辑器切换设备/属性时给出合法初值） */
export function defaultValueOf(property: DeviceProperty): string {
  if (property === DeviceProperty.POWER) {
    return 'true';
  }
  if (property === DeviceProperty.AC_MODE) {
    return 'COOL';
  }
  if (property === DeviceProperty.BRIGHTNESS || property === DeviceProperty.OPEN_PERCENT) {
    return '50';
  }
  return Fmt.propertyMin(property).toString();
}

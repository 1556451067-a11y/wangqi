/** 展示格式化工具：设备/属性/条件/动作/时间/舒适度文案 */
import { AcMode, DeviceProperty, DeviceState, DeviceType } from '../model/Device';
import { EnvSpec, MetricType } from '../model/Env';
import { CompareOp, Comparator, MatchMode, Rule, RuleAction, opSymbol } from '../model/Rule';

export class Fmt {
  static typeLabel(t: DeviceType): string {
    if (t === DeviceType.AC) {
      return '空调';
    }
    if (t === DeviceType.CURTAIN) {
      return '窗帘';
    }
    if (t === DeviceType.HUMIDIFIER) {
      return '加湿器';
    }
    if (t === DeviceType.PURIFIER) {
      return '空气净化器';
    }
    return '主灯';
  }

  static typeIcon(t: DeviceType): string {
    if (t === DeviceType.AC) {
      return 'ic_ac';
    }
    if (t === DeviceType.CURTAIN) {
      return 'ic_curtain';
    }
    if (t === DeviceType.HUMIDIFIER) {
      return 'ic_humidifier';
    }
    if (t === DeviceType.PURIFIER) {
      return 'ic_purifier';
    }
    return 'ic_light';
  }

  static propertyLabel(p: DeviceProperty): string {
    if (p === DeviceProperty.POWER) {
      return '开关';
    }
    if (p === DeviceProperty.BRIGHTNESS) {
      return '亮度';
    }
    if (p === DeviceProperty.COLOR_TEMP) {
      return '色温';
    }
    if (p === DeviceProperty.TARGET_TEMP) {
      return '目标温度';
    }
    if (p === DeviceProperty.AC_MODE) {
      return '运行模式';
    }
    if (p === DeviceProperty.OPEN_PERCENT) {
      return '开合度';
    }
    return '档位';
  }

  /** 属性值类型：BOOL / PERCENT / TEMP / KELVIN / LEVEL / MODE */
  static propertyKind(p: DeviceProperty): string {
    if (p === DeviceProperty.POWER) {
      return 'BOOL';
    }
    if (p === DeviceProperty.AC_MODE) {
      return 'MODE';
    }
    if (p === DeviceProperty.TARGET_TEMP) {
      return 'TEMP';
    }
    if (p === DeviceProperty.COLOR_TEMP) {
      return 'KELVIN';
    }
    if (p === DeviceProperty.LEVEL) {
      return 'LEVEL';
    }
    return 'PERCENT';
  }

  static propertyMin(p: DeviceProperty): number {
    if (p === DeviceProperty.TARGET_TEMP) {
      return 16;
    }
    if (p === DeviceProperty.COLOR_TEMP) {
      return 2700;
    }
    if (p === DeviceProperty.LEVEL) {
      return 1;
    }
    return 0;
  }

  static propertyMax(p: DeviceProperty): number {
    if (p === DeviceProperty.TARGET_TEMP) {
      return 30;
    }
    if (p === DeviceProperty.COLOR_TEMP) {
      return 6500;
    }
    if (p === DeviceProperty.LEVEL) {
      return 3;
    }
    return 100;
  }

  static propertyStep(p: DeviceProperty): number {
    if (p === DeviceProperty.COLOR_TEMP) {
      return 100;
    }
    if (p === DeviceProperty.TARGET_TEMP) {
      return 0.5;
    }
    return 1;
  }

  static propertyUnit(p: DeviceProperty): string {
    if (p === DeviceProperty.BRIGHTNESS || p === DeviceProperty.OPEN_PERCENT) {
      return '%';
    }
    if (p === DeviceProperty.TARGET_TEMP) {
      return '℃';
    }
    if (p === DeviceProperty.COLOR_TEMP) {
      return 'K';
    }
    if (p === DeviceProperty.LEVEL) {
      return '档';
    }
    return '';
  }

  static acModeLabel(m: AcMode): string {
    if (m === AcMode.DRY) {
      return '除湿';
    }
    if (m === AcMode.FAN) {
      return '送风';
    }
    if (m === AcMode.AUTO) {
      return '自动';
    }
    return '制冷';
  }

  static clampProperty(p: DeviceProperty, value: number): number {
    const lo = Fmt.propertyMin(p);
    const hi = Fmt.propertyMax(p);
    let v = Math.round(value * 2) / 2;
    if (v < lo) {
      v = lo;
    }
    if (v > hi) {
      v = hi;
    }
    return v;
  }

  /** 将属性值格式化为界面文案 */
  static propertyValueText(p: DeviceProperty, value: string): string {
    if (p === DeviceProperty.POWER) {
      return value === 'true' ? '开' : '关';
    }
    if (p === DeviceProperty.AC_MODE) {
      if (value === 'DRY') {
        return '除湿';
      }
      if (value === 'FAN') {
        return '送风';
      }
      if (value === 'AUTO') {
        return '自动';
      }
      return '制冷';
    }
    const n = Number(value);
    if (isNaN(n)) {
      return value;
    }
    if (p === DeviceProperty.TARGET_TEMP) {
      return (Math.round(n * 2) / 2).toString() + '℃';
    }
    if (p === DeviceProperty.COLOR_TEMP) {
      return Math.round(n).toString() + 'K';
    }
    if (p === DeviceProperty.LEVEL) {
      return Math.round(n).toString() + ' 档';
    }
    return Math.round(n).toString() + '%';
  }

  static deviceValueText(d: DeviceState, p: DeviceProperty, value: string): string {
    return Fmt.propertyValueText(p, value);
  }

  /** 设备卡片副标题：如「亮度 60% · 色温 4200K」 */
  static deviceSummary(d: DeviceState): string {
    if (d.type === DeviceType.LIGHT) {
      if (!d.power) {
        return '已关闭';
      }
      return '亮度 ' + Math.round(d.brightness) + '% · ' + Math.round(d.colorTemp) + 'K';
    }
    if (d.type === DeviceType.AC) {
      if (!d.power) {
        return '已关闭';
      }
      return Fmt.acModeLabel(d.acMode) + ' · ' + Fmt.propertyValueText(DeviceProperty.TARGET_TEMP,
        d.targetTemp.toString());
    }
    if (d.type === DeviceType.CURTAIN) {
      return '开合 ' + Math.round(d.openPercent) + '%';
    }
    if (!d.power) {
      return '已关闭';
    }
    return '运行中 · ' + Math.round(d.level) + ' 档';
  }

  /** 条件文案：温度 ≥ 28℃ */
  static comparatorText(c: Comparator): string {
    return EnvSpec.label(c.metric) + ' ' + opSymbol(c.op) + ' ' + EnvSpec.format(c.metric, c.value);
  }

  static conditionSummary(rule: Rule): string {
    const joiner = rule.matchMode === MatchMode.ANY ? ' 或 ' : ' 且 ';
    let text = '';
    for (let i = 0; i < rule.conditions.length; i++) {
      if (i > 0) {
        text += joiner;
      }
      text += Fmt.comparatorText(rule.conditions[i]);
    }
    return text.length > 0 ? text : '未设置条件';
  }

  static actionText(a: RuleAction): string {
    return Fmt.propertyLabel(a.property) + ' → ' + Fmt.propertyValueText(a.property, a.value);
  }

  static actionSummary(rule: Rule): string {
    let text = '';
    for (let i = 0; i < rule.actions.length; i++) {
      if (i > 0) {
        text += ' · ';
      }
      text += Fmt.actionText(rule.actions[i]);
    }
    return text.length > 0 ? text : '未设置动作';
  }

  static greeting(hour: number): string {
    if (hour < 6) {
      return '夜深了';
    }
    if (hour < 11) {
      return '早上好';
    }
    if (hour < 14) {
      return '中午好';
    }
    if (hour < 18) {
      return '下午好';
    }
    return '晚上好';
  }

  static two(n: number): string {
    return n < 10 ? '0' + n.toString() : n.toString();
  }

  static timeHM(ts: number): string {
    if (ts <= 0) {
      return '--:--';
    }
    const d = new Date(ts);
    return Fmt.two(d.getHours()) + ':' + Fmt.two(d.getMinutes());
  }

  static timeFull(ts: number): string {
    if (ts <= 0) {
      return '--';
    }
    const d = new Date(ts);
    return (d.getMonth() + 1).toString() + '-' + Fmt.two(d.getDate()) + ' ' +
      Fmt.two(d.getHours()) + ':' + Fmt.two(d.getMinutes()) + ':' + Fmt.two(d.getSeconds());
  }

  static relativeTime(ts: number, now: number): string {
    if (ts <= 0) {
      return '尚未触发';
    }
    const diff = Math.max(0, now - ts);
    const min = Math.floor(diff / 60000);
    if (min < 1) {
      return '刚刚';
    }
    if (min < 60) {
      return min.toString() + ' 分钟前';
    }
    const hour = Math.floor(min / 60);
    if (hour < 24) {
      return hour.toString() + ' 小时前';
    }
    return Math.floor(hour / 24).toString() + ' 天前';
  }

  static comfortLabel(score: number): string {
    if (score >= 85) {
      return '优';
    }
    if (score >= 70) {
      return '良';
    }
    if (score >= 55) {
      return '一般';
    }
    return '差';
  }

  /** 条件实际值文案 */
  static metricValueText(metric: MetricType, value: number): string {
    return EnvSpec.format(metric, value);
  }

  static compareText(op: CompareOp): string {
    return opSymbol(op);
  }
}

/**
 * 种子数据（SPEC §4.2）：5 台设备、5 条规则（含双条件与可复现冲突）、4 组预设场景。
 * 首次启动/重置后播种；createdAt 使用固定基准时间，保证排序与冲突演示可复现。
 */
import { AcMode, DeviceProperty, DeviceState, DeviceType } from '../model/Device';
import { EnvMetrics, MetricType } from '../model/Env';
import { Comparator, CompareOp, MatchMode, Rule, RuleAction } from '../model/Rule';
import { Scenario } from '../model/Scenario';

export class SeedData {
  static readonly SEED_VERSION: number = 1;
  /** 固定基准时间（2025-01-01 00:00:00 UTC），让种子规则 createdAt 稳定可复现 */
  static readonly BASE_TIME: number = 1735689600000;

  static readonly DEV_LIGHT: string = 'dev_light';
  static readonly DEV_AC: string = 'dev_ac';
  static readonly DEV_CURTAIN: string = 'dev_curtain';
  static readonly DEV_HUMIDIFIER: string = 'dev_humidifier';
  static readonly DEV_PURIFIER: string = 'dev_purifier';

  static deviceIds(): string[] {
    return [SeedData.DEV_LIGHT, SeedData.DEV_AC, SeedData.DEV_CURTAIN, SeedData.DEV_HUMIDIFIER,
      SeedData.DEV_PURIFIER];
  }

  /** 5 台设备初始状态（严格按 SPEC 4.2） */
  static devices(): DeviceState[] {
    const list: DeviceState[] = [];
    list.push(new DeviceState(SeedData.DEV_LIGHT, DeviceType.LIGHT, '主灯', true, 60, 4200, 26,
      AcMode.COOL, 0, 1, 0));
    list.push(new DeviceState(SeedData.DEV_AC, DeviceType.AC, '空调', false, 0, 4200, 26,
      AcMode.COOL, 0, 1, 0));
    list.push(new DeviceState(SeedData.DEV_CURTAIN, DeviceType.CURTAIN, '窗帘', true, 0, 4200, 26,
      AcMode.COOL, 80, 1, 0));
    list.push(new DeviceState(SeedData.DEV_HUMIDIFIER, DeviceType.HUMIDIFIER, '加湿器', false, 0,
      4200, 26, AcMode.COOL, 0, 1, 0));
    list.push(new DeviceState(SeedData.DEV_PURIFIER, DeviceType.PURIFIER, '净化器', false, 0,
      4200, 26, AcMode.COOL, 0, 1, 0));
    return list;
  }

  private static cond(metric: MetricType, op: CompareOp, value: number): Comparator {
    return new Comparator(metric, op, value);
  }

  private static act(deviceId: string, property: DeviceProperty, value: string): RuleAction {
    return new RuleAction(deviceId, property, value);
  }

  /** 5 条种子规则（严格按 SPEC 4.2；规则 3 按 lead 最终决定为 3 个动作） */
  static rules(): Rule[] {
    const list: Rule[] = [];

    // 1) 高温降温 P8：温度 ≥ 28 → 空调开、目标 24℃、制冷
    const r1: Comparator[] = [SeedData.cond(MetricType.TEMPERATURE, CompareOp.GTE, 28)];
    const a1: RuleAction[] = [
      SeedData.act(SeedData.DEV_AC, DeviceProperty.POWER, 'true'),
      SeedData.act(SeedData.DEV_AC, DeviceProperty.TARGET_TEMP, '24'),
      SeedData.act(SeedData.DEV_AC, DeviceProperty.AC_MODE, AcMode.COOL)
    ];
    list.push(new Rule('rule_hot_cool', '高温降温', true, 8, MatchMode.ALL, r1, a1,
      SeedData.BASE_TIME, SeedData.BASE_TIME, 0, 0));

    // 2) 闷热除湿 P9：温度 ≥ 25 且 湿度 ≥ 70 → 空调开、目标 25℃、除湿（与规则 1 冲突，P9 胜）
    const r2: Comparator[] = [
      SeedData.cond(MetricType.TEMPERATURE, CompareOp.GTE, 25),
      SeedData.cond(MetricType.HUMIDITY, CompareOp.GTE, 70)
    ];
    const a2: RuleAction[] = [
      SeedData.act(SeedData.DEV_AC, DeviceProperty.POWER, 'true'),
      SeedData.act(SeedData.DEV_AC, DeviceProperty.TARGET_TEMP, '25'),
      SeedData.act(SeedData.DEV_AC, DeviceProperty.AC_MODE, AcMode.DRY)
    ];
    list.push(new Rule('rule_humid_dry', '闷热除湿', true, 9, MatchMode.ALL, r2, a2,
      SeedData.BASE_TIME + 1000, SeedData.BASE_TIME + 1000, 0, 0));

    // 3) 暗光夜读 P6：光照 ≤ 120 → 主灯开、亮度 70、色温 4000
    const r3: Comparator[] = [SeedData.cond(MetricType.LUX, CompareOp.LTE, 120)];
    const a3: RuleAction[] = [
      SeedData.act(SeedData.DEV_LIGHT, DeviceProperty.POWER, 'true'),
      SeedData.act(SeedData.DEV_LIGHT, DeviceProperty.BRIGHTNESS, '70'),
      SeedData.act(SeedData.DEV_LIGHT, DeviceProperty.COLOR_TEMP, '4000')
    ];
    list.push(new Rule('rule_dark_read', '暗光夜读', true, 6, MatchMode.ALL, r3, a3,
      SeedData.BASE_TIME + 2000, SeedData.BASE_TIME + 2000, 0, 0));

    // 4) 空气净化 P5：PM2.5 ≥ 75 → 净化器开、3 档
    const r4: Comparator[] = [SeedData.cond(MetricType.PM25, CompareOp.GTE, 75)];
    const a4: RuleAction[] = [
      SeedData.act(SeedData.DEV_PURIFIER, DeviceProperty.POWER, 'true'),
      SeedData.act(SeedData.DEV_PURIFIER, DeviceProperty.LEVEL, '3')
    ];
    list.push(new Rule('rule_air_purify', '空气净化', true, 5, MatchMode.ALL, r4, a4,
      SeedData.BASE_TIME + 3000, SeedData.BASE_TIME + 3000, 0, 0));

    // 5) 梅雨关窗 P7：湿度 ≥ 85 且 温度 ≤ 24 → 窗帘 0、加湿器关
    const r5: Comparator[] = [
      SeedData.cond(MetricType.HUMIDITY, CompareOp.GTE, 85),
      SeedData.cond(MetricType.TEMPERATURE, CompareOp.LTE, 24)
    ];
    const a5: RuleAction[] = [
      SeedData.act(SeedData.DEV_CURTAIN, DeviceProperty.OPEN_PERCENT, '0'),
      SeedData.act(SeedData.DEV_HUMIDIFIER, DeviceProperty.POWER, 'false')
    ];
    list.push(new Rule('rule_rain_close', '梅雨关窗', true, 7, MatchMode.ALL, r5, a5,
      SeedData.BASE_TIME + 4000, SeedData.BASE_TIME + 4000, 0, 0));

    return list;
  }

  /** 4 组预设场景（严格按 SPEC 4.2 环境数值） */
  static scenarios(): Scenario[] {
    const list: Scenario[] = [];
    list.push(new Scenario('scn_hot_night', '深夜闷热', '高温高湿的深夜，降温与除湿规则同时命中，演示优先级冲突',
      'moon', new EnvMetrics(29.5, 78, 40, 35, 0), true, SeedData.BASE_TIME));
    list.push(new Scenario('scn_rainy', '梅雨返潮', '回南天湿度飙升，自动关窗并停用加湿器',
      'humidity', new EnvMetrics(23, 88, 260, 18, 0), true, SeedData.BASE_TIME + 1000));
    list.push(new Scenario('scn_sunny', '午后强光', '午后西晒，室内升温，自动开启制冷',
      'sun', new EnvMetrics(31, 55, 900, 60, 0), true, SeedData.BASE_TIME + 2000));
    list.push(new Scenario('scn_haze', '雾霾自习', 'PM2.5 偏高，净化器满档运行',
      'pm25', new EnvMetrics(26, 60, 420, 120, 0), true, SeedData.BASE_TIME + 3000));
    return list;
  }
}

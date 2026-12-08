/**
 * 舒适度评分与摘要文案（SPEC §5）
 *
 * 评分思路：温度/湿度/PM2.5/光照 四个子项各按"偏离理想值"扣分，再按权重加权：
 * - 温度最适合睡眠/自习区间 22-26℃，取 24℃ 为理想点，每偏离 1℃ 扣 8 分；
 * - 湿度理想 50%，每偏离 1% 扣 1.5 分；
 * - PM2.5 越低越好，每 1μg/m³ 扣 1 分；
 * - 光照理想 300lx，每偏离 40lx 扣 1 分。
 */
import { EnvMetrics } from '../model/Env';
import { Rule } from '../model/Rule';

/** 舒适度等级：text 用于展示，colorKey 供 Theme 映射（EXCELLENT/GOOD/FAIR/POOR） */
export class ComfortLevel {
  text: string = '';
  colorKey: string = '';

  constructor(text: string = '', colorKey: string = '') {
    this.text = text;
    this.colorKey = colorKey;
  }
}

export class Metrics {
  private static safe(env: EnvMetrics): EnvMetrics {
    return env.withSafeFallback();
  }

  /** 0-100 的舒适度分（四舍五入取整） */
  static comfortScore(env: EnvMetrics): number {
    const safe: EnvMetrics = Metrics.safe(env);

    const tempDelta: number = Math.abs(safe.temperature - 24);
    let tempScore: number = 100 - tempDelta * 8;
    if (tempScore < 0) {
      tempScore = 0;
    }

    const humidityDelta: number = Math.abs(safe.humidity - 50);
    let humidityScore: number = 100 - humidityDelta * 1.5;
    if (humidityScore < 0) {
      humidityScore = 0;
    }

    let pmScore: number = 100 - safe.pm25;
    if (pmScore < 0) {
      pmScore = 0;
    }

    const luxDelta: number = Math.abs(safe.lux - 300);
    let luxScore: number = 100 - luxDelta / 40;
    if (luxScore < 0) {
      luxScore = 0;
    }

    let score: number = 0.35 * tempScore + 0.25 * humidityScore + 0.25 * pmScore +
      0.15 * luxScore;
    if (score < 0) {
      score = 0;
    }
    if (score > 100) {
      score = 100;
    }
    return Math.round(score);
  }

  /** 分数 → 等级（阈值与 Formatters.comfortLabel 保持一致） */
  static comfortLevel(score: number): ComfortLevel {
    if (score >= 85) {
      return new ComfortLevel('优', 'EXCELLENT');
    }
    if (score >= 70) {
      return new ComfortLevel('良', 'GOOD');
    }
    if (score >= 55) {
      return new ComfortLevel('一般', 'FAIR');
    }
    return new ComfortLevel('差', 'POOR');
  }

  private static airQuality(pm25: number): string {
    if (pm25 < 35) {
      return '空气优';
    }
    if (pm25 < 75) {
      return '空气良';
    }
    if (pm25 < 115) {
      return '轻度污染';
    }
    if (pm25 < 150) {
      return '中度污染';
    }
    return '重度污染';
  }

  /** 首页 Hero 状态文案，如「2 条规则已就绪 · 空气优」 */
  static summaryText(env: EnvMetrics, rules: Rule[]): string {
    const safe: EnvMetrics = Metrics.safe(env);
    let enabled: number = 0;
    for (let i = 0; i < rules.length; i++) {
      if (rules[i].enabled) {
        enabled = enabled + 1;
      }
    }
    return enabled.toString() + ' 条规则已就绪 · ' + Metrics.airQuality(safe.pm25);
  }
}

/** SPEC 命名风格的独立函数导出（与 Metrics 静态方法等价） */
export function comfortScore(env: EnvMetrics): number {
  return Metrics.comfortScore(env);
}

export function comfortLevel(score: number): ComfortLevel {
  return Metrics.comfortLevel(score);
}

export function summaryText(env: EnvMetrics, rules: Rule[]): string {
  return Metrics.summaryText(env, rules);
}

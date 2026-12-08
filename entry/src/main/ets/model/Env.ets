/** 模拟环境数据与指标定义 */

export enum MetricType {
  TEMPERATURE = 'TEMPERATURE',
  HUMIDITY = 'HUMIDITY',
  LUX = 'LUX',
  PM25 = 'PM25'
}

export function parseMetric(s: string): MetricType {
  if (s === 'HUMIDITY') {
    return MetricType.HUMIDITY;
  }
  if (s === 'LUX') {
    return MetricType.LUX;
  }
  if (s === 'PM25') {
    return MetricType.PM25;
  }
  return MetricType.TEMPERATURE;
}

export class EnvMetrics {
  temperature: number;
  humidity: number;
  lux: number;
  pm25: number;
  updatedAt: number;

  constructor(temperature: number = 24, humidity: number = 50, lux: number = 300,
    pm25: number = 30, updatedAt: number = 0) {
    this.temperature = temperature;
    this.humidity = humidity;
    this.lux = lux;
    this.pm25 = pm25;
    this.updatedAt = updatedAt;
  }

  clone(): EnvMetrics {
    return new EnvMetrics(this.temperature, this.humidity, this.lux, this.pm25, this.updatedAt);
  }

  valueOf(metric: MetricType): number {
    if (metric === MetricType.HUMIDITY) {
      return this.humidity;
    }
    if (metric === MetricType.LUX) {
      return this.lux;
    }
    if (metric === MetricType.PM25) {
      return this.pm25;
    }
    return this.temperature;
  }

  setValue(metric: MetricType, value: number): void {
    if (metric === MetricType.HUMIDITY) {
      this.humidity = value;
    } else if (metric === MetricType.LUX) {
      this.lux = value;
    } else if (metric === MetricType.PM25) {
      this.pm25 = value;
    } else {
      this.temperature = value;
    }
  }

  static safeDefault(): EnvMetrics {
    return new EnvMetrics(22, 50, 300, 30, 0);
  }

  toJson(): string {
    return envToJson(this);
  }

  static fromJson(s: string): EnvMetrics | null {
    return envFromJson(s);
  }

  /** 环境快照是否含非法/缺失字段（引擎与展示前兜底用） */
  hasMissingField(): boolean {
    return isNaN(this.temperature) || isNaN(this.humidity) || isNaN(this.lux) ||
      isNaN(this.pm25);
  }

  /** 缺字段时逐项回退到安全默认值，返回新对象（不修改原快照） */
  withSafeFallback(): EnvMetrics {
    return new EnvMetrics(
      isNaN(this.temperature) ? 22 : this.temperature,
      isNaN(this.humidity) ? 50 : this.humidity,
      isNaN(this.lux) ? 300 : this.lux,
      isNaN(this.pm25) ? 30 : this.pm25,
      this.updatedAt
    );
  }
}

interface EnvJson {
  temperature: number;
  humidity: number;
  lux: number;
  pm25: number;
  updatedAt: number;
}

export function envToJson(env: EnvMetrics): string {
  const j: EnvJson = {
    temperature: env.temperature, humidity: env.humidity, lux: env.lux,
    pm25: env.pm25, updatedAt: env.updatedAt
  };
  return JSON.stringify(j);
}

export function envFromJson(s: string): EnvMetrics | null {
  try {
    const j = JSON.parse(s) as EnvJson;
    const t = Number(j.temperature);
    const h = Number(j.humidity);
    const l = Number(j.lux);
    const p = Number(j.pm25);
    if (isNaN(t) || isNaN(h) || isNaN(l) || isNaN(p)) {
      return null;
    }
    return new EnvMetrics(t, h, l, p, Number(j.updatedAt));
  } catch (e) {
    return null;
  }
}

/** 指标取值范围、单位与中文名（UI、引擎共用） */
export class EnvSpec {
  static min(metric: MetricType): number {
    if (metric === MetricType.TEMPERATURE) {
      return 16;
    }
    if (metric === MetricType.HUMIDITY) {
      return 20;
    }
    if (metric === MetricType.LUX) {
      return 0;
    }
    return 0;
  }

  static max(metric: MetricType): number {
    if (metric === MetricType.TEMPERATURE) {
      return 35;
    }
    if (metric === MetricType.HUMIDITY) {
      return 95;
    }
    if (metric === MetricType.LUX) {
      return 2000;
    }
    return 300;
  }

  static step(metric: MetricType): number {
    if (metric === MetricType.TEMPERATURE) {
      return 0.5;
    }
    if (metric === MetricType.HUMIDITY) {
      return 1;
    }
    if (metric === MetricType.LUX) {
      return 10;
    }
    return 1;
  }

  static unit(metric: MetricType): string {
    if (metric === MetricType.TEMPERATURE) {
      return '℃';
    }
    if (metric === MetricType.HUMIDITY) {
      return '%';
    }
    if (metric === MetricType.LUX) {
      return 'lx';
    }
    return 'μg/m³';
  }

  static label(metric: MetricType): string {
    if (metric === MetricType.TEMPERATURE) {
      return '温度';
    }
    if (metric === MetricType.HUMIDITY) {
      return '湿度';
    }
    if (metric === MetricType.LUX) {
      return '光照';
    }
    return 'PM2.5';
  }

  static icon(metric: MetricType): string {
    if (metric === MetricType.TEMPERATURE) {
      return 'ic_thermo';
    }
    if (metric === MetricType.HUMIDITY) {
      return 'ic_humidity';
    }
    if (metric === MetricType.LUX) {
      return 'ic_lux';
    }
    return 'ic_pm25';
  }

  static clamp(metric: MetricType, value: number): number {
    const lo = EnvSpec.min(metric);
    const hi = EnvSpec.max(metric);
    if (value < lo) {
      return lo;
    }
    if (value > hi) {
      return hi;
    }
    return value;
  }

  /** 指标的自然语言展示，如 29.5℃ */
  static format(metric: MetricType, value: number): string {
    let text = '';
    if (metric === MetricType.TEMPERATURE) {
      text = value.toFixed(1);
    } else {
      text = Math.round(value).toString();
    }
    return text + EnvSpec.unit(metric);
  }
}

/**
 * SPEC 4 中约定的取值范围类名（EnvSpec 为既有实现，此处提供同义门面，避免调用方按 SPEC 书写时找不到符号）。
 */
export class EnvRanges {
  static readonly TEMPERATURE_MIN: number = 16;
  static readonly TEMPERATURE_MAX: number = 35;
  static readonly HUMIDITY_MIN: number = 20;
  static readonly HUMIDITY_MAX: number = 95;
  static readonly LUX_MIN: number = 0;
  static readonly LUX_MAX: number = 2000;
  static readonly PM25_MIN: number = 0;
  static readonly PM25_MAX: number = 300;

  static clamp(metric: MetricType, value: number): number {
    return EnvSpec.clamp(metric, value);
  }

  static rangeOf(metric: MetricType): number[] {
    return [EnvSpec.min(metric), EnvSpec.max(metric)];
  }

  static unitOf(metric: MetricType): string {
    return EnvSpec.unit(metric);
  }

  static labelOf(metric: MetricType): string {
    return EnvSpec.label(metric);
  }
}

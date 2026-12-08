/** 设备类型与状态模型 */

export enum DeviceType {
  LIGHT = 'LIGHT',
  AC = 'AC',
  CURTAIN = 'CURTAIN',
  HUMIDIFIER = 'HUMIDIFIER',
  PURIFIER = 'PURIFIER'
}

export enum AcMode {
  COOL = 'COOL',
  DRY = 'DRY',
  FAN = 'FAN',
  AUTO = 'AUTO'
}

export enum DeviceProperty {
  POWER = 'POWER',
  BRIGHTNESS = 'BRIGHTNESS',
  COLOR_TEMP = 'COLOR_TEMP',
  TARGET_TEMP = 'TARGET_TEMP',
  AC_MODE = 'AC_MODE',
  OPEN_PERCENT = 'OPEN_PERCENT',
  LEVEL = 'LEVEL'
}

export function parseDeviceType(s: string): DeviceType {
  if (s === 'AC') {
    return DeviceType.AC;
  }
  if (s === 'CURTAIN') {
    return DeviceType.CURTAIN;
  }
  if (s === 'HUMIDIFIER') {
    return DeviceType.HUMIDIFIER;
  }
  if (s === 'PURIFIER') {
    return DeviceType.PURIFIER;
  }
  return DeviceType.LIGHT;
}

export function parseAcMode(s: string): AcMode {
  if (s === 'DRY') {
    return AcMode.DRY;
  }
  if (s === 'FAN') {
    return AcMode.FAN;
  }
  if (s === 'AUTO') {
    return AcMode.AUTO;
  }
  return AcMode.COOL;
}

export function parseDeviceProperty(s: string): DeviceProperty {
  if (s === 'BRIGHTNESS') {
    return DeviceProperty.BRIGHTNESS;
  }
  if (s === 'COLOR_TEMP') {
    return DeviceProperty.COLOR_TEMP;
  }
  if (s === 'TARGET_TEMP') {
    return DeviceProperty.TARGET_TEMP;
  }
  if (s === 'AC_MODE') {
    return DeviceProperty.AC_MODE;
  }
  if (s === 'OPEN_PERCENT') {
    return DeviceProperty.OPEN_PERCENT;
  }
  if (s === 'LEVEL') {
    return DeviceProperty.LEVEL;
  }
  return DeviceProperty.POWER;
}

/** 设备当前状态（可持久化） */
export class DeviceState {
  id: string;
  type: DeviceType;
  name: string;
  power: boolean;
  brightness: number;
  colorTemp: number;
  targetTemp: number;
  acMode: AcMode;
  openPercent: number;
  level: number;
  updatedAt: number;

  constructor(id: string = '', type: DeviceType = DeviceType.LIGHT, name: string = '',
    power: boolean = false, brightness: number = 0, colorTemp: number = 4200,
    targetTemp: number = 26, acMode: AcMode = AcMode.COOL, openPercent: number = 0,
    level: number = 1, updatedAt: number = 0) {
    this.id = id;
    this.type = type;
    this.name = name;
    this.power = power;
    this.brightness = brightness;
    this.colorTemp = colorTemp;
    this.targetTemp = targetTemp;
    this.acMode = acMode;
    this.openPercent = openPercent;
    this.level = level;
    this.updatedAt = updatedAt;
  }

  clone(): DeviceState {
    const d = new DeviceState(this.id, this.type, this.name, this.power, this.brightness,
      this.colorTemp, this.targetTemp, this.acMode, this.openPercent, this.level, this.updatedAt);
    return d;
  }

  toJson(): string {
    return deviceToJson(this);
  }

  static fromJson(s: string): DeviceState | null {
    return deviceFromJson(s);
  }

  /** 属性转为可存储的字符串值 */
  readProperty(p: DeviceProperty): string {
    if (p === DeviceProperty.POWER) {
      return this.power ? 'true' : 'false';
    }
    if (p === DeviceProperty.BRIGHTNESS) {
      return this.brightness.toString();
    }
    if (p === DeviceProperty.COLOR_TEMP) {
      return this.colorTemp.toString();
    }
    if (p === DeviceProperty.TARGET_TEMP) {
      return this.targetTemp.toString();
    }
    if (p === DeviceProperty.AC_MODE) {
      return this.acMode;
    }
    if (p === DeviceProperty.OPEN_PERCENT) {
      return this.openPercent.toString();
    }
    return this.level.toString();
  }

  /** 属性写回，值必须已通过 clamp 校验 */
  writeProperty(p: DeviceProperty, value: string): void {
    if (p === DeviceProperty.POWER) {
      this.power = value === 'true';
    } else if (p === DeviceProperty.BRIGHTNESS) {
      this.brightness = Number(value);
    } else if (p === DeviceProperty.COLOR_TEMP) {
      this.colorTemp = Number(value);
    } else if (p === DeviceProperty.TARGET_TEMP) {
      this.targetTemp = Number(value);
    } else if (p === DeviceProperty.AC_MODE) {
      this.acMode = parseAcMode(value);
    } else if (p === DeviceProperty.OPEN_PERCENT) {
      this.openPercent = Number(value);
    } else {
      this.level = Number(value);
    }
  }
}

interface DeviceJson {
  id: string;
  type: string;
  name: string;
  power: boolean;
  brightness: number;
  colorTemp: number;
  targetTemp: number;
  acMode: string;
  openPercent: number;
  level: number;
  updatedAt: number;
}

export function deviceToJson(d: DeviceState): string {
  const j: DeviceJson = {
    id: d.id, type: d.type, name: d.name, power: d.power, brightness: d.brightness,
    colorTemp: d.colorTemp, targetTemp: d.targetTemp, acMode: d.acMode,
    openPercent: d.openPercent, level: d.level, updatedAt: d.updatedAt
  };
  return JSON.stringify(j);
}

export function deviceFromJson(s: string): DeviceState | null {
  try {
    const j = JSON.parse(s) as DeviceJson;
    return new DeviceState(j.id, parseDeviceType(j.type), j.name, j.power === true,
      Number(j.brightness), Number(j.colorTemp), Number(j.targetTemp), parseAcMode(j.acMode),
      Number(j.openPercent), Number(j.level), Number(j.updatedAt));
  } catch (e) {
    return null;
  }
}

/** 由数据库行字段重建设备（Data 层使用，异常输入按安全默认值兜底） */
export function deviceFromParts(id: string, type: string, name: string, power: number,
  brightness: number, colorTemp: number, targetTemp: number, acMode: string,
  openPercent: number, level: number, updatedAt: number): DeviceState {
  return new DeviceState(id, parseDeviceType(type), name, power !== 0, Number(brightness),
    Number(colorTemp), Number(targetTemp), parseAcMode(acMode), Number(openPercent),
    Number(level), Number(updatedAt));
}

/** 是否有值类型物理意义（防止 NaN 落库/渲染） */
export function isValidDeviceState(d: DeviceState): boolean {
  if (isNaN(d.brightness) || isNaN(d.colorTemp) || isNaN(d.targetTemp)) {
    return false;
  }
  if (isNaN(d.openPercent) || isNaN(d.level) || isNaN(d.updatedAt)) {
    return false;
  }
  return true;
}

/** 某设备类型可写的属性集合 */
export function propertiesOf(type: DeviceType): DeviceProperty[] {
  if (type === DeviceType.LIGHT) {
    return [DeviceProperty.POWER, DeviceProperty.BRIGHTNESS, DeviceProperty.COLOR_TEMP];
  }
  if (type === DeviceType.AC) {
    return [DeviceProperty.POWER, DeviceProperty.TARGET_TEMP, DeviceProperty.AC_MODE];
  }
  if (type === DeviceType.CURTAIN) {
    return [DeviceProperty.OPEN_PERCENT];
  }
  return [DeviceProperty.POWER, DeviceProperty.LEVEL];
}

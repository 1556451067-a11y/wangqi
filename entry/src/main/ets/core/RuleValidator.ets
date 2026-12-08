/**
 * 规则校验与规范化（SPEC §3.3 / §7）
 *
 * - validate：返回 errors（阻断保存）/ warnings（提示）；
 * - normalize：trim 名称、priority 钳到 1-10、动作值钳制，返回新对象（不修改入参）；
 * - precheck：保存前冲突预检，找出与其他已启用规则可能写同一设备属性的情况，返回 warning 文案。
 */
import { DeviceProperty, DeviceState } from '../model/Device';
import { EnvSpec } from '../model/Env';
import { Comparator, Rule, RuleAction, ValidationResult } from '../model/Rule';
import { Fmt } from '../common/Formatters';
import { RuleEngine } from './RuleEngine';
import { SeedData } from './SeedData';

export class RuleValidator {
  static readonly NAME_MAX: number = 20;
  static readonly PRIORITY_MIN: number = 1;
  static readonly PRIORITY_MAX: number = 10;
  static readonly CONDITION_MIN: number = 1;
  static readonly CONDITION_MAX: number = 3;
  static readonly ACTION_MIN: number = 1;
  static readonly ACTION_MAX: number = 3;

  /** 规范化：trim 名称、priority 钳制、动作值钳制；返回新 Rule，不修改入参 */
  static normalize(rule: Rule): Rule {
    let priority: number = Math.round(rule.priority);
    if (isNaN(priority)) {
      priority = 5;
    }
    if (priority < RuleValidator.PRIORITY_MIN) {
      priority = RuleValidator.PRIORITY_MIN;
    }
    if (priority > RuleValidator.PRIORITY_MAX) {
      priority = RuleValidator.PRIORITY_MAX;
    }

    const conds: Comparator[] = [];
    for (let i = 0; i < rule.conditions.length; i++) {
      conds.push(rule.conditions[i].clone());
    }
    const acts: RuleAction[] = [];
    for (let i = 0; i < rule.actions.length; i++) {
      const action: RuleAction = rule.actions[i];
      const normalizedValue: string | null = RuleEngine.normalizeActionValue(action.property,
        action.value);
      if (normalizedValue !== null) {
        acts.push(new RuleAction(action.deviceId, action.property, normalizedValue));
      } else {
        // 非法值保留原样，交给 validate 报错（避免 normalize 静默改语义）
        acts.push(action.clone());
      }
    }

    return new Rule(rule.id, rule.name.trim(), rule.enabled, priority, rule.matchMode, conds, acts,
      rule.createdAt, rule.updatedAt, rule.lastTriggeredAt, rule.triggerCount);
  }

  private static knownDevices(devices: DeviceState[] | undefined): DeviceState[] {
    if (devices !== undefined) {
      return devices;
    }
    return SeedData.devices();
  }

  private static findDevice(list: DeviceState[], id: string): DeviceState | null {
    for (let i = 0; i < list.length; i++) {
      if (list[i].id === id) {
        return list[i];
      }
    }
    return null;
  }

  /** 校验规则：名称/优先级/条件数/动作数/阈值范围/设备与属性兼容/动作值合法 */
  static validate(rule: Rule, devices?: DeviceState[]): ValidationResult {
    const result: ValidationResult = new ValidationResult();
    const name: string = rule.name.trim();
    if (name.length === 0) {
      result.addError('规则名称不能为空');
    } else if (name.length > RuleValidator.NAME_MAX) {
      result.addError('规则名称不能超过 ' + RuleValidator.NAME_MAX + ' 个字符');
    }

    if (isNaN(rule.priority) || rule.priority < RuleValidator.PRIORITY_MIN ||
      rule.priority > RuleValidator.PRIORITY_MAX) {
      result.addError('优先级必须在 ' + RuleValidator.PRIORITY_MIN + '-' +
        RuleValidator.PRIORITY_MAX + ' 之间');
    }

    if (rule.conditions.length < RuleValidator.CONDITION_MIN) {
      result.addError('至少需要 1 个触发条件');
    }
    if (rule.conditions.length > RuleValidator.CONDITION_MAX) {
      result.addError('触发条件最多 ' + RuleValidator.CONDITION_MAX + ' 个');
    }
    for (let i = 0; i < rule.conditions.length; i++) {
      const c: Comparator = rule.conditions[i];
      const low: number = EnvSpec.min(c.metric);
      const high: number = EnvSpec.max(c.metric);
      if (isNaN(c.value) || c.value < low || c.value > high) {
        result.addError('条件「' + EnvSpec.label(c.metric) + '」阈值必须在 ' + low + '-' + high +
          EnvSpec.unit(c.metric) + ' 之间');
      }
    }

    if (rule.actions.length < RuleValidator.ACTION_MIN) {
      result.addError('至少需要 1 个执行动作');
    }
    if (rule.actions.length > RuleValidator.ACTION_MAX) {
      result.addError('执行动作最多 ' + RuleValidator.ACTION_MAX + ' 个');
    }

    const known: DeviceState[] = RuleValidator.knownDevices(devices);
    for (let i = 0; i < rule.actions.length; i++) {
      const action: RuleAction = rule.actions[i];
      const device: DeviceState | null = RuleValidator.findDevice(known, action.deviceId);
      if (device === null) {
        result.addError('第 ' + (i + 1) + ' 个动作指向不存在的设备：' + action.deviceId);
        continue;
      }
      if (!RuleEngine.isPropertyCompatible(device.type, action.property)) {
        result.addError('设备「' + device.name + '」不支持属性「' +
          Fmt.propertyLabel(action.property) + '」');
        continue;
      }
      if (RuleEngine.normalizeActionValue(action.property, action.value) === null) {
        result.addError('设备「' + device.name + '」的「' + Fmt.propertyLabel(action.property) +
          '」动作值非法：' + action.value);
      }
    }

    // 同一规则内重复写同一设备属性：允许但不推荐（引擎会按"一致/覆盖"处理）
    for (let i = 0; i < rule.actions.length; i++) {
      for (let j = i + 1; j < rule.actions.length; j++) {
        const a: RuleAction = rule.actions[i];
        const b: RuleAction = rule.actions[j];
        if (a.deviceId === b.deviceId && a.property === b.property) {
          result.addWarning('第 ' + (i + 1) + ' 与第 ' + (j + 1) +
            ' 个动作控制同一设备属性，后者可能覆盖前者');
        }
      }
    }

    result.ok = result.errors.length === 0;
    return result;
  }

  /**
   * 冲突预检：找出与其他已启用规则可能同时控制同一设备属性的情况。
   * 返回 warning 文案数组（空数组=无潜在冲突）。
   */
  static precheck(rule: Rule, rules: Rule[], devices?: DeviceState[]): string[] {
    const warnings: string[] = [];
    const known: DeviceState[] = RuleValidator.knownDevices(devices);
    for (let r = 0; r < rules.length; r++) {
      const other: Rule = rules[r];
      if (other.id === rule.id || !other.enabled) {
        continue;
      }
      let hitDeviceId: string = '';
      let hitProperty: DeviceProperty = DeviceProperty.POWER;
      let hit: boolean = false;
      for (let a = 0; a < rule.actions.length && !hit; a++) {
        for (let b = 0; b < other.actions.length; b++) {
          if (rule.actions[a].deviceId === other.actions[b].deviceId &&
            rule.actions[a].property === other.actions[b].property) {
            hit = true;
            hitDeviceId = rule.actions[a].deviceId;
            hitProperty = rule.actions[a].property;
            break;
          }
        }
      }
      if (!hit) {
        continue;
      }
      const device: DeviceState | null = RuleValidator.findDevice(known, hitDeviceId);
      const deviceName: string = device !== null ? device.name : '该设备';
      const text: string = '与『' + other.name + '』可能同时控制' + deviceName + '的' +
        Fmt.propertyLabel(hitProperty) + '，将按优先级裁决';
      let exists: boolean = false;
      for (let w = 0; w < warnings.length; w++) {
        if (warnings[w] === text) {
          exists = true;
          break;
        }
      }
      if (!exists) {
        warnings.push(text);
      }
    }
    return warnings;
  }
}

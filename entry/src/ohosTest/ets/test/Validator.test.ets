/**
 * 规则校验单元测试（2 条）
 * 覆盖：空名称/空条件/空动作拒绝（异常类）、优先级与名称规范化（正常类）
 */
import { describe, it, expect } from '@ohos/hypium';
import { DeviceProperty, DeviceState } from '../../../main/ets/model/Device';
import { MetricType } from '../../../main/ets/model/Env';
import {
  Comparator,
  CompareOp,
  MatchMode,
  Rule,
  RuleAction,
  ValidationResult
} from '../../../main/ets/model/Rule';
import { RuleValidator } from '../../../main/ets/core/RuleValidator';
import { SeedData } from '../../../main/ets/core/SeedData';

function envRule(priority: number, name: string): Rule {
  const conditions: Comparator[] = [new Comparator(MetricType.TEMPERATURE, CompareOp.GTE, 28)];
  const actions: RuleAction[] = [
    new RuleAction(SeedData.DEV_AC, DeviceProperty.POWER, 'true')
  ];
  return new Rule('rule_' + priority.toString(), name, true, priority, MatchMode.ALL, conditions,
    actions, 0, 0, 0, 0);
}

export default function validatorTest() {
  describe('RuleValidatorTest', () => {
    it('空名称空条件空动作被拒绝', 0, () => {
      const invalid: Rule = new Rule('rule_invalid', '   ', true, 5, MatchMode.ALL, [], [], 0, 0,
        0, 0);
      const devices: DeviceState[] = SeedData.devices();
      const result: ValidationResult = RuleValidator.validate(invalid, devices);
      expect(result.ok).assertFalse();
      expect(result.errors.length >= 1).assertTrue();
      expect(result.errors.length >= 3).assertTrue();
      expect(result.errors[0]).assertContain('名称');

      // 缺失条件的规则
      const noCondition: Rule = new Rule('rule_no_cond', '没有条件的规则', true, 5, MatchMode.ALL,
        [], [new RuleAction(SeedData.DEV_LIGHT, DeviceProperty.POWER, 'true')], 0, 0, 0, 0);
      const noConditionResult: ValidationResult = RuleValidator.validate(noCondition, devices);
      expect(noConditionResult.ok).assertFalse();
      expect(noConditionResult.errors.length >= 1).assertTrue();

      // 缺失动作的规则
      const noAction: Rule = new Rule('rule_no_action', '没有动作的规则', true, 5, MatchMode.ALL,
        [new Comparator(MetricType.TEMPERATURE, CompareOp.GTE, 28)], [], 0, 0, 0, 0);
      const noActionResult: ValidationResult = RuleValidator.validate(noAction, devices);
      expect(noActionResult.ok).assertFalse();
      expect(noActionResult.errors.length >= 1).assertTrue();

      // 合法规则应通过；非法动作值会被拒绝
      const valid: Rule = envRule(5, '高温开空调');
      expect(RuleValidator.validate(valid, devices).ok).assertTrue();
      const badValue: Rule = new Rule('rule_bad_value', '非法值规则', true, 5, MatchMode.ALL,
        [new Comparator(MetricType.TEMPERATURE, CompareOp.GTE, 28)],
        [new RuleAction(SeedData.DEV_AC, DeviceProperty.AC_MODE, 'TURBO')], 0, 0, 0, 0);
      expect(RuleValidator.validate(badValue, devices).ok).assertFalse();
    });

    it('优先级与名称规范化', 0, () => {
      const raw: Rule = envRule(99, '  高温降温  ');
      const normalized: Rule = RuleValidator.normalize(raw);
      expect(normalized.priority).assertEqual(10);
      expect(normalized.name).assertEqual('高温降温');
      // 规范化不修改入参
      expect(raw.priority).assertEqual(99);
      expect(raw.name).assertEqual('  高温降温  ');

      const low: Rule = RuleValidator.normalize(envRule(-5, '低温规则'));
      expect(low.priority).assertEqual(1);

      // 动作值也会被钳制（亮度 120 → 100）
      const clampRaw: Rule = new Rule('rule_clamp', '钳制规则', true, 6, MatchMode.ALL,
        [new Comparator(MetricType.LUX, CompareOp.LTE, 120)],
        [new RuleAction(SeedData.DEV_LIGHT, DeviceProperty.BRIGHTNESS, '120')], 0, 0, 0, 0);
      const clampNormalized: Rule = RuleValidator.normalize(clampRaw);
      expect(clampNormalized.actions[0].value).assertEqual('100');

      // 冲突预检：与同写空调目标温度的启用规则应给出 warning
      const draft: Rule = new Rule('rule_draft', '新降温规则', true, 7, MatchMode.ALL,
        [new Comparator(MetricType.TEMPERATURE, CompareOp.GTE, 30)],
        [new RuleAction(SeedData.DEV_AC, DeviceProperty.TARGET_TEMP, '23')], 0, 0, 0, 0);
      const warnings: string[] = RuleValidator.precheck(draft, SeedData.rules(),
        SeedData.devices());
      expect(warnings.length >= 1).assertTrue();
      expect(warnings[0]).assertContain('可能同时控制');
    });
  });
}

/**
 * 规则引擎单元测试（8 条）—— 纯逻辑，不依赖 UIAbility context / RDB
 * 覆盖：单条件/双条件/边界阈值/同属性冲突/同优先级裁决/非法动作跳过/越界钳制
 */
import { describe, it, expect } from '@ohos/hypium';
import { AcMode, DeviceProperty, DeviceState } from '../../../main/ets/model/Device';
import { EnvMetrics, MetricType } from '../../../main/ets/model/Env';
import {
  Comparator,
  CompareOp,
  Conflict,
  MatchMode,
  Rule,
  RuleAction
} from '../../../main/ets/model/Rule';
import { RuleEngine } from '../../../main/ets/core/RuleEngine';
import { SeedData } from '../../../main/ets/core/SeedData';

function envOf(t: number, h: number, lux: number, pm: number): EnvMetrics {
  return new EnvMetrics(t, h, lux, pm, 1700000000000);
}

function findDevice(list: DeviceState[], id: string): DeviceState | null {
  for (let i = 0; i < list.length; i++) {
    if (list[i].id === id) {
      return list[i];
    }
  }
  return null;
}

function countConflictByProperty(plan_conflicts: Conflict[], property: DeviceProperty): number {
  let count: number = 0;
  for (let i = 0; i < plan_conflicts.length; i++) {
    if (plan_conflicts[i].property === property) {
      count = count + 1;
    }
  }
  return count;
}

function simpleRule(id: string, createdAt: number, brightnessValue: string): Rule {
  const conditions: Comparator[] = [new Comparator(MetricType.TEMPERATURE, CompareOp.GTE, 0)];
  const actions: RuleAction[] = [
    new RuleAction(SeedData.DEV_LIGHT, DeviceProperty.BRIGHTNESS, brightnessValue)
  ];
  return new Rule(id, '同名规则' + id, true, 8, MatchMode.ALL, conditions, actions, createdAt,
    createdAt, 0, 0);
}

export default function ruleEngineTest() {
  describe('RuleEngineTest', () => {
    it('单条件高温触发空调', 0, () => {
      const plan = RuleEngine.execute(SeedData.rules(), envOf(29, 50, 300, 30),
        SeedData.devices());
      expect(plan.matched.length).assertEqual(1);
      expect(plan.matched[0].ruleId).assertEqual('rule_hot_cool');
      expect(plan.matched[0].ruleName).assertEqual('高温降温');
      const ac: DeviceState | null = findDevice(plan.devices, SeedData.DEV_AC);
      expect(ac !== null).assertTrue();
      if (ac !== null) {
        expect(ac.power).assertTrue();
        expect(ac.targetTemp).assertEqual(24);
        expect(ac.acMode).assertEqual(AcMode.COOL);
      }
      // 单条件规则只应写入空调，其他设备保持种子值
      const light: DeviceState | null = findDevice(plan.devices, SeedData.DEV_LIGHT);
      expect(light !== null).assertTrue();
      if (light !== null) {
        expect(light.brightness).assertEqual(60);
      }
    });

    it('双条件除湿规则', 0, () => {
      const plan = RuleEngine.execute(SeedData.rules(), envOf(26, 72, 300, 30),
        SeedData.devices());
      expect(plan.matched.length).assertEqual(1);
      expect(plan.matched[0].ruleId).assertEqual('rule_humid_dry');
      expect(plan.matched[0].conditions.length).assertEqual(2);
      expect(plan.matched[0].conditions[0].satisfied).assertTrue();
      expect(plan.matched[0].conditions[1].satisfied).assertTrue();
      const ac: DeviceState | null = findDevice(plan.devices, SeedData.DEV_AC);
      expect(ac !== null).assertTrue();
      if (ac !== null) {
        expect(ac.power).assertTrue();
        expect(ac.targetTemp).assertEqual(25);
        expect(ac.acMode).assertEqual(AcMode.DRY);
      }
    });

    it('双条件缺一不命中', 0, () => {
      const plan = RuleEngine.execute(SeedData.rules(), envOf(26, 69, 300, 30),
        SeedData.devices());
      expect(plan.matched.length).assertEqual(0);
      expect(plan.changes.length).assertEqual(0);
      expect(plan.conflicts.length).assertEqual(0);
    });

    it('阈值相等按大于等于命中', 0, () => {
      const equalPlan = RuleEngine.execute(SeedData.rules(), envOf(28.0, 50, 300, 30),
        SeedData.devices());
      expect(equalPlan.matched.length).assertEqual(1);
      expect(equalPlan.matched[0].ruleId).assertEqual('rule_hot_cool');
      const belowPlan = RuleEngine.execute(SeedData.rules(), envOf(27.99, 50, 300, 30),
        SeedData.devices());
      expect(belowPlan.matched.length).assertEqual(0);
    });

    it('同属性冲突高优先级胜', 0, () => {
      // 深夜闷热：规则 2(P9) 与规则 1(P8) 同写空调目标温度/模式
      const plan = RuleEngine.execute(SeedData.rules(), envOf(29.5, 78, 40, 35),
        SeedData.devices());
      expect(plan.matched.length).assertEqual(3);
      // 排除顺序：P9 → P8 → P6
      expect(plan.matched[0].ruleId).assertEqual('rule_humid_dry');
      expect(plan.matched[1].ruleId).assertEqual('rule_hot_cool');
      expect(plan.matched[2].ruleId).assertEqual('rule_dark_read');
      // 目标温度冲突恰好 1 处，胜者为 P9『闷热除湿』
      expect(countConflictByProperty(plan.conflicts, DeviceProperty.TARGET_TEMP)).assertEqual(1);
      let targetWinner: string = '';
      for (let i = 0; i < plan.conflicts.length; i++) {
        if (plan.conflicts[i].property === DeviceProperty.TARGET_TEMP) {
          targetWinner = plan.conflicts[i].winnerRuleName;
        }
      }
      expect(targetWinner).assertEqual('闷热除湿');
      // 总冲突 2 处：目标温度 24→25 + 运行模式 COOL→DRY；POWER 同值不算冲突
      expect(plan.conflicts.length).assertEqual(2);
      const ac: DeviceState | null = findDevice(plan.devices, SeedData.DEV_AC);
      expect(ac !== null).assertTrue();
      if (ac !== null) {
        expect(ac.targetTemp).assertEqual(25);
        expect(ac.acMode).assertEqual(AcMode.DRY);
        expect(ac.power).assertTrue();
      }
      // 被覆盖动作标记 overridden=true 且 note 指向胜出规则
      let overriddenFound: boolean = false;
      for (let i = 0; i < plan.actions.length; i++) {
        const step = plan.actions[i];
        if (step.ruleId === 'rule_hot_cool' && step.property === DeviceProperty.TARGET_TEMP) {
          expect(step.overridden).assertTrue();
          expect(step.note).assertContain('闷热除湿');
          overriddenFound = true;
        }
      }
      expect(overriddenFound).assertTrue();
    });

    it('同优先级按创建时间裁决', 0, () => {
      const early: Rule = simpleRule('rule_early', 1000, '45');
      const late: Rule = simpleRule('rule_late', 2000, '90');
      // 故意把后创建者放前面，验证排序而非入参顺序决定裁决
      const order: Rule[] = [late, early];
      const plan = RuleEngine.execute(order, envOf(24, 50, 300, 30), SeedData.devices());
      expect(plan.matched.length).assertEqual(2);
      expect(plan.matched[0].ruleId).assertEqual('rule_early');
      expect(plan.conflicts.length).assertEqual(1);
      expect(plan.conflicts[0].winnerRuleId).assertEqual('rule_early');
      expect(plan.conflicts[0].loserRuleIds.length).assertEqual(1);
      expect(plan.conflicts[0].loserRuleIds[0]).assertEqual('rule_late');
      expect(plan.conflicts[0].reason).assertContain('优先级相同');
      const light: DeviceState | null = findDevice(plan.devices, SeedData.DEV_LIGHT);
      expect(light !== null).assertTrue();
      if (light !== null) {
        expect(light.brightness).assertEqual(45);
      }
    });

    it('非法动作被跳过不崩溃', 0, () => {
      const conditions: Comparator[] = [new Comparator(MetricType.TEMPERATURE, CompareOp.GTE, 0)];
      const ghostActions: RuleAction[] = [
        new RuleAction('dev_ghost', DeviceProperty.POWER, 'true')
      ];
      const ghostRule: Rule = new Rule('rule_ghost', '未知设备规则', true, 5, MatchMode.ALL,
        conditions, ghostActions, 1000, 1000, 0, 0);
      const plan = RuleEngine.execute([ghostRule], envOf(24, 50, 300, 30), SeedData.devices());
      expect(plan.matched.length).assertEqual(1);
      expect(plan.skipped.length).assertEqual(1);
      expect(plan.skipped[0]).assertContain('未知设备');
      expect(plan.changes.length).assertEqual(0);

      // AC_MODE 只接受 COOL/DRY/FAN/AUTO，'TURBO' 非法 → 跳过且模式不变
      const modeActions: RuleAction[] = [
        new RuleAction(SeedData.DEV_AC, DeviceProperty.AC_MODE, 'TURBO')
      ];
      const modeRule: Rule = new Rule('rule_bad_mode', '非法模式规则', true, 5, MatchMode.ALL,
        conditions, modeActions, 1000, 1000, 0, 0);
      const modePlan = RuleEngine.execute([modeRule], envOf(24, 50, 300, 30),
        SeedData.devices());
      expect(modePlan.skipped.length).assertEqual(1);
      expect(modePlan.skipped[0]).assertContain('非法动作值');
      const ac: DeviceState | null = findDevice(modePlan.devices, SeedData.DEV_AC);
      expect(ac !== null).assertTrue();
      if (ac !== null) {
        expect(ac.acMode).assertEqual(AcMode.COOL);
      }
    });

    it('越界动作值被钳制', 0, () => {
      const conditions: Comparator[] = [new Comparator(MetricType.TEMPERATURE, CompareOp.GTE, 0)];
      const actions: RuleAction[] = [
        new RuleAction(SeedData.DEV_LIGHT, DeviceProperty.BRIGHTNESS, '120'),
        new RuleAction(SeedData.DEV_LIGHT, DeviceProperty.COLOR_TEMP, '9000'),
        new RuleAction(SeedData.DEV_AC, DeviceProperty.TARGET_TEMP, '10'),
        new RuleAction(SeedData.DEV_PURIFIER, DeviceProperty.LEVEL, '9')
      ];
      const rule: Rule = new Rule('rule_clamp', '越界钳制规则', true, 5, MatchMode.ALL,
        conditions, actions, 1000, 1000, 0, 0);
      const plan = RuleEngine.execute([rule], envOf(24, 50, 300, 30), SeedData.devices());
      expect(plan.skipped.length).assertEqual(0);
      const light: DeviceState | null = findDevice(plan.devices, SeedData.DEV_LIGHT);
      const ac: DeviceState | null = findDevice(plan.devices, SeedData.DEV_AC);
      const purifier: DeviceState | null = findDevice(plan.devices, SeedData.DEV_PURIFIER);
      expect(light !== null).assertTrue();
      expect(ac !== null).assertTrue();
      expect(purifier !== null).assertTrue();
      if (light !== null) {
        expect(light.brightness).assertEqual(100);
        expect(light.colorTemp).assertEqual(6500);
      }
      if (ac !== null) {
        expect(ac.targetTemp).assertEqual(16);
      }
      if (purifier !== null) {
        expect(purifier.level).assertEqual(3);
      }
    });
  });
}

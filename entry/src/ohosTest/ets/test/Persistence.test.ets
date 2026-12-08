/**
 * 持久化相关单元测试（2 条）
 * 不依赖 UIAbility context：以「序列化往返 + 列表恢复」模拟 Repository 的落库/读取，
 * 以「坏 JSON / 空串」验证降级路径返回安全默认值且不抛异常。
 */
import { describe, it, expect } from '@ohos/hypium';
import { DeviceProperty, DeviceState } from '../../../main/ets/model/Device';
import { EnvMetrics, envFromJson, envToJson, MetricType } from '../../../main/ets/model/Env';
import {
  Comparator,
  CompareOp,
  MatchMode,
  Rule,
  RuleAction,
  ruleFromJson,
  ruleToJson
} from '../../../main/ets/model/Rule';
import { logFromJson } from '../../../main/ets/model/Log';
import { Scenario, scenarioFromJson } from '../../../main/ets/model/Scenario';
import { AppSettings } from '../../../main/ets/model/Settings';
import { deviceFromJson } from '../../../main/ets/model/Device';
import { SeedData } from '../../../main/ets/core/SeedData';

function buildRule(): Rule {
  const conditions: Comparator[] = [
    new Comparator(MetricType.TEMPERATURE, CompareOp.GTE, 28),
    new Comparator(MetricType.HUMIDITY, CompareOp.LTE, 60)
  ];
  const actions: RuleAction[] = [
    new RuleAction(SeedData.DEV_AC, DeviceProperty.POWER, 'true'),
    new RuleAction(SeedData.DEV_AC, DeviceProperty.TARGET_TEMP, '24'),
    new RuleAction(SeedData.DEV_AC, DeviceProperty.AC_MODE, 'COOL')
  ];
  return new Rule('rule_round_trip', '往返规则', true, 8, MatchMode.ALL, conditions, actions,
    1700000000000, 1700000001000, 1700000002000, 7);
}

export default function persistenceTest() {
  describe('PersistenceTest', () => {
    it('序列化往返与仓储恢复', 0, () => {
      const rule: Rule = buildRule();
      const text: string = ruleToJson(rule);
      const back: Rule | null = ruleFromJson(text);
      expect(back !== null).assertTrue();
      if (back === null) {
        expect(true).assertFalse();
        return;
      }
      expect(back.id).assertEqual(rule.id);
      expect(back.name).assertEqual(rule.name);
      expect(back.enabled).assertEqual(rule.enabled);
      expect(back.priority).assertEqual(rule.priority);
      expect(back.matchMode).assertEqual(rule.matchMode);
      expect(back.createdAt).assertEqual(rule.createdAt);
      expect(back.updatedAt).assertEqual(rule.updatedAt);
      expect(back.lastTriggeredAt).assertEqual(rule.lastTriggeredAt);
      expect(back.triggerCount).assertEqual(rule.triggerCount);
      expect(back.conditions.length).assertEqual(2);
      expect(back.conditions[0].metric).assertEqual(MetricType.TEMPERATURE);
      expect(back.conditions[0].op).assertEqual(CompareOp.GTE);
      expect(back.conditions[0].value).assertEqual(28);
      expect(back.actions.length).assertEqual(3);
      expect(back.actions[1].property).assertEqual(DeviceProperty.TARGET_TEMP);
      expect(back.actions[1].value).assertEqual('24');
      expect(back.actions[2].value).assertEqual('COOL');
      // 可逆性：再次序列化结果字符串一致（字段顺序固定）
      expect(back.toJson()).assertEqual(text);
      // 静态 fromJson 与自由函数一致
      const viaStatic: Rule | null = Rule.fromJson(text);
      expect(viaStatic !== null).assertTrue();
      if (viaStatic !== null) {
        expect(viaStatic.id).assertEqual(rule.id);
      }

      // 模拟仓储恢复：Rule[] → 字符串数组 → JSON 文本 → 逐条反序列化
      const seedRules: Rule[] = SeedData.rules();
      const texts: string[] = [];
      texts.push(ruleToJson(rule));
      for (let i = 0; i < seedRules.length; i++) {
        texts.push(ruleToJson(seedRules[i]));
      }
      const serialized: string = JSON.stringify(texts);
      const parsedTexts: string[] = JSON.parse(serialized) as string[];
      expect(parsedTexts.length).assertEqual(6);
      const restoredFirst: Rule | null = ruleFromJson(parsedTexts[0]);
      const restoredSeed: Rule | null = ruleFromJson(parsedTexts[1]);
      expect(restoredFirst !== null).assertTrue();
      expect(restoredSeed !== null).assertTrue();
      if (restoredSeed !== null) {
        expect(restoredSeed.id).assertEqual('rule_hot_cool');
        expect(restoredSeed.name).assertEqual('高温降温');
      }

      // 设备 / 环境 / 场景同样可往返（设备状态落库依赖此能力）
      const ac: DeviceState = SeedData.devices()[1];
      const deviceBack: DeviceState | null = deviceFromJson(ac.toJson());
      expect(deviceBack !== null).assertTrue();
      if (deviceBack !== null) {
        expect(deviceBack.id).assertEqual('dev_ac');
        expect(deviceBack.type).assertEqual(ac.type);
        expect(deviceBack.targetTemp).assertEqual(26);
        expect(deviceBack.acMode).assertEqual(ac.acMode);
      }

      const env: EnvMetrics = new EnvMetrics(29.5, 78, 40, 35, 1700000000000);
      const envBack: EnvMetrics | null = envFromJson(envToJson(env));
      expect(envBack !== null).assertTrue();
      if (envBack !== null) {
        expect(envBack.temperature).assertEqual(29.5);
        expect(envBack.pm25).assertEqual(35);
      }

      const scenario: Scenario = SeedData.scenarios()[0];
      const scenarioBack: Scenario | null = scenarioFromJson(scenario.toJson());
      expect(scenarioBack !== null).assertTrue();
      if (scenarioBack !== null) {
        expect(scenarioBack.name).assertEqual('深夜闷热');
        expect(scenarioBack.env.humidity).assertEqual(78);
      }
    });

    it('空库与坏 JSON 不崩溃', 0, () => {
      // 空串 / 非法 JSON / 缺字段：一律返回 null 或安全默认，不抛异常
      expect(ruleFromJson('')).assertNull();
      expect(ruleFromJson('{bad json}')).assertNull();
      expect(Rule.fromJson('')).assertNull();
      expect(envFromJson('') === null).assertTrue();
      expect(envFromJson('{"temperature":"abc","humidity":50,"lux":300,"pm25":30}') === null)
        .assertTrue();
      expect(deviceFromJson('{bad}')).assertNull();
      expect(scenarioFromJson('{"id":"scn_bad","name":"坏场景"}')).assertNull();
      expect(logFromJson('not-a-json')).assertNull();
      expect(AppSettings.fromJson('')).assertNull();

      // 安全默认环境：22℃ / 50% / 300lx / PM2.5 30（SPEC 1.2 兜底值）
      const safe: EnvMetrics = EnvMetrics.safeDefault();
      expect(safe.temperature).assertEqual(22);
      expect(safe.humidity).assertEqual(50);
      expect(safe.lux).assertEqual(300);
      expect(safe.pm25).assertEqual(30);
      // 缺字段快照的兜底不修改原对象，返回新对象
      const broken: EnvMetrics = new EnvMetrics(NaN, NaN, 300, 30, 0);
      const fallback: EnvMetrics = broken.withSafeFallback();
      expect(fallback.temperature).assertEqual(22);
      expect(fallback.humidity).assertEqual(50);
      expect(isNaN(broken.temperature)).assertTrue();
    });
  });
}

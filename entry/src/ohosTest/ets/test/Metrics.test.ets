/**
 * 舒适度评分单元测试（1 条）
 * 覆盖：理想环境得分与等级、极端环境得分显著更低、摘要文案
 */
import { describe, it, expect } from '@ohos/hypium';
import { EnvMetrics } from '../../../main/ets/model/Env';
import { Rule } from '../../../main/ets/model/Rule';
import {
  ComfortLevel,
  Metrics,
  comfortLevel,
  comfortScore,
  summaryText
} from '../../../main/ets/core/Metrics';
import { SeedData } from '../../../main/ets/core/SeedData';

export default function metricsTest() {
  describe('MetricsTest', () => {
    it('舒适度评分与等级', 0, () => {
      // 理想环境：24℃ / 50% / 300lx / PM2.5 15
      const ideal: EnvMetrics = new EnvMetrics(24, 50, 300, 15, 1700000000000);
      const idealScore: number = Metrics.comfortScore(ideal);
      expect(idealScore >= 85).assertTrue();
      expect(idealScore <= 100).assertTrue();

      const idealLevel: ComfortLevel = Metrics.comfortLevel(idealScore);
      expect(idealLevel.text).assertEqual('优');
      expect(idealLevel.colorKey).assertEqual('EXCELLENT');

      // 独立函数导出与静态方法一致（SPEC §5 命名）
      expect(comfortScore(ideal)).assertEqual(idealScore);
      expect(comfortLevel(idealScore).text).assertEqual('优');

      // 极端环境：35℃ / 95% / 2000lx / PM2.5 300 → 明显更差
      const extreme: EnvMetrics = new EnvMetrics(35, 95, 2000, 300, 1700000000000);
      const extremeScore: number = Metrics.comfortScore(extreme);
      expect(extremeScore < idealScore).assertTrue();
      expect(extremeScore < 55).assertTrue();
      expect(Metrics.comfortLevel(extremeScore).text).assertEqual('差');

      // 摘要文案：启用规则数 + 空气质量
      const rules: Rule[] = SeedData.rules();
      const summary: string = Metrics.summaryText(ideal, rules);
      expect(summary).assertContain('5 条规则已就绪');
      expect(summary).assertContain('空气优');
      expect(summaryText(ideal, rules)).assertEqual(summary);

      // 空规则列表也不应崩溃
      expect(Metrics.summaryText(ideal, [])).assertContain('0 条规则已就绪');
    });
  });
}

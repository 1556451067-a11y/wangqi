/**
 * Hypium 测试套件入口（模板约定：default export 一个 testsuite 函数，runner 自动调用）
 * 共 13 条用例：RuleEngine 8 + Validator 2 + Metrics 1 + Persistence 2。
 */
import ruleEngineTest from './RuleEngine.test';
import validatorTest from './Validator.test';
import metricsTest from './Metrics.test';
import persistenceTest from './Persistence.test';

export default function testsuite() {
  ruleEngineTest();
  validatorTest();
  metricsTest();
  persistenceTest();
}

/** 应用设置与偏好模型 */
import { EnvMetrics } from './Env';

export class AppSettings {
  themeMode: string;
  lastEnv: EnvMetrics;
  lastScenarioId: string;
  autoRun: boolean;
  launchCount: number;
  seedVersion: number;
  lastSavedAt: number;

  constructor(themeMode: string = 'dark', lastEnv: EnvMetrics = EnvMetrics.safeDefault(),
    lastScenarioId: string = '', autoRun: boolean = false, launchCount: number = 0,
    seedVersion: number = 0, lastSavedAt: number = 0) {
    this.themeMode = themeMode;
    this.lastEnv = lastEnv;
    this.lastScenarioId = lastScenarioId;
    this.autoRun = autoRun;
    this.launchCount = launchCount;
    this.seedVersion = seedVersion;
    this.lastSavedAt = lastSavedAt;
  }
}

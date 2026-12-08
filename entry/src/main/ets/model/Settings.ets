/** 应用设置与偏好模型 */
import { EnvMetrics, envFromJson, envToJson } from './Env';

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

  clone(): AppSettings {
    return new AppSettings(this.themeMode, this.lastEnv.clone(), this.lastScenarioId, this.autoRun,
      this.launchCount, this.seedVersion, this.lastSavedAt);
  }

  toJson(): string {
    const j: SettingsJson = {
      themeMode: this.themeMode, lastEnv: envToJson(this.lastEnv),
      lastScenarioId: this.lastScenarioId, autoRun: this.autoRun,
      launchCount: this.launchCount, seedVersion: this.seedVersion,
      lastSavedAt: this.lastSavedAt
    };
    return JSON.stringify(j);
  }

  static fromJson(s: string): AppSettings | null {
    try {
      const j = JSON.parse(s) as SettingsJson;
      const parsed: EnvMetrics | null = envFromJson(j.lastEnv);
      const env: EnvMetrics = parsed !== null ? parsed : EnvMetrics.safeDefault();
      return new AppSettings(j.themeMode === 'light' ? 'light' : 'dark', env,
        j.lastScenarioId, j.autoRun === true, Number(j.launchCount), Number(j.seedVersion),
        Number(j.lastSavedAt));
    } catch (e) {
      return null;
    }
  }
}

interface SettingsJson {
  themeMode: string;
  lastEnv: string;
  lastScenarioId: string;
  autoRun: boolean;
  launchCount: number;
  seedVersion: number;
  lastSavedAt: number;
}

/** 由 Preferences 分键值重建设置（坏值逐项兜底，绝不抛异常） */
export function settingsFromParts(themeMode: string, lastEnvJson: string, lastScenarioId: string,
  launchCount: number, seedVersion: number, lastSavedAt: number): AppSettings {
  const parsed: EnvMetrics | null = envFromJson(lastEnvJson);
  const env: EnvMetrics = parsed !== null ? parsed : EnvMetrics.safeDefault();
  return new AppSettings(themeMode === 'light' ? 'light' : 'dark', env, lastScenarioId, false,
    isNaN(launchCount) ? 0 : launchCount, isNaN(seedVersion) ? 0 : seedVersion,
    isNaN(lastSavedAt) ? 0 : lastSavedAt);
}

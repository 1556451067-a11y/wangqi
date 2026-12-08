/**
 * Preferences 持久化（SPEC §6.2）
 *
 * light 级键值存储，name = qiju_prefs；每次变更后 flush。
 * 键与 AppSettings 一一对应：theme_mode / last_env / last_scenario_id /
 * launch_count / seed_version / last_saved_at。
 * 所有异常 catch 后返回安全默认值，绝不抛给 UI。
 */
import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { AppSettings, settingsFromParts } from '../model/Settings';
import { envToJson } from '../model/Env';

/** Preferences 键名（报告/分析文档与源码保持一致） */
export class PrefKeys {
  static readonly THEME_MODE: string = 'theme_mode';
  static readonly LAUNCH_COUNT: string = 'launch_count';
  static readonly SEED_VERSION: string = 'seed_version';
  static readonly LAST_ENV: string = 'last_env';
  static readonly LAST_SCENARIO_ID: string = 'last_scenario_id';
  static readonly LAST_SAVED_AT: string = 'last_saved_at';
}

const PREF_NAME: string = 'qiju_prefs';

export class PreferenceStore {
  private static sInstance: PreferenceStore | null = null;

  static instance(): PreferenceStore {
    if (PreferenceStore.sInstance === null) {
      PreferenceStore.sInstance = new PreferenceStore();
    }
    return PreferenceStore.sInstance;
  }

  private prefs: preferences.Preferences | null = null;
  private ready: boolean = false;
  lastError: string = '';

  isReady(): boolean {
    return this.ready;
  }

  /** 幂等初始化 */
  async init(context: common.Context): Promise<boolean> {
    if (this.ready) {
      return true;
    }
    try {
      this.prefs = await preferences.getPreferences(context, { name: PREF_NAME });
      this.ready = true;
      this.lastError = '';
      return true;
    } catch (err) {
      const e = err as BusinessError;
      this.prefs = null;
      this.ready = false;
      this.lastError = 'Preferences 初始化失败：' + e.message;
      return false;
    }
  }

  private async put(key: string, value: string | number | boolean): Promise<boolean> {
    if (!this.ready || this.prefs === null) {
      return false;
    }
    try {
      await this.prefs.put(key, value);
      return true;
    } catch (err) {
      const e = err as BusinessError;
      this.lastError = '写入偏好失败：' + e.message;
      return false;
    }
  }

  async putString(key: string, value: string): Promise<boolean> {
    return this.put(key, value);
  }

  async putNumber(key: string, value: number): Promise<boolean> {
    return this.put(key, value);
  }

  async getString(key: string, fallback: string): Promise<string> {
    if (!this.ready || this.prefs === null) {
      return fallback;
    }
    try {
      const value: preferences.ValueType = await this.prefs.get(key, fallback);
      if (typeof value === 'string') {
        return value;
      }
      return fallback;
    } catch (err) {
      return fallback;
    }
  }

  async getNumber(key: string, fallback: number): Promise<number> {
    if (!this.ready || this.prefs === null) {
      return fallback;
    }
    try {
      const value: preferences.ValueType = await this.prefs.get(key, fallback);
      if (typeof value === 'number') {
        return value;
      }
      return fallback;
    } catch (err) {
      return fallback;
    }
  }

  async deleteKey(key: string): Promise<boolean> {
    if (!this.ready || this.prefs === null) {
      return false;
    }
    try {
      await this.prefs.delete(key);
      return true;
    } catch (err) {
      const e = err as BusinessError;
      this.lastError = '删除偏好失败：' + e.message;
      return false;
    }
  }

  /** 每次变更后 flush，保证杀进程后不丢 */
  async flush(): Promise<boolean> {
    if (!this.ready || this.prefs === null) {
      return false;
    }
    try {
      await this.prefs.flush();
      return true;
    } catch (err) {
      const e = err as BusinessError;
      this.lastError = '偏好落盘失败：' + e.message;
      return false;
    }
  }

  /** 读取全部设置（逐键兜底，坏 JSON 回退安全默认环境） */
  async loadSettings(): Promise<AppSettings> {
    const themeMode: string = await this.getString(PrefKeys.THEME_MODE, 'dark');
    const lastEnvJson: string = await this.getString(PrefKeys.LAST_ENV, '');
    const lastScenarioId: string = await this.getString(PrefKeys.LAST_SCENARIO_ID, '');
    const launchCount: number = await this.getNumber(PrefKeys.LAUNCH_COUNT, 0);
    const seedVersion: number = await this.getNumber(PrefKeys.SEED_VERSION, 0);
    const lastSavedAt: number = await this.getNumber(PrefKeys.LAST_SAVED_AT, 0);
    return settingsFromParts(themeMode, lastEnvJson, lastScenarioId, launchCount, seedVersion,
      lastSavedAt);
  }

  /** 写入全部设置并 flush */
  async saveSettings(settings: AppSettings): Promise<boolean> {
    await this.putString(PrefKeys.THEME_MODE, settings.themeMode === 'light' ? 'light' : 'dark');
    await this.putString(PrefKeys.LAST_ENV, envToJson(settings.lastEnv));
    await this.putString(PrefKeys.LAST_SCENARIO_ID, settings.lastScenarioId);
    await this.putNumber(PrefKeys.LAUNCH_COUNT, settings.launchCount);
    await this.putNumber(PrefKeys.SEED_VERSION, settings.seedVersion);
    await this.putNumber(PrefKeys.LAST_SAVED_AT, settings.lastSavedAt);
    return this.flush();
  }

  async getSeedVersion(): Promise<number> {
    return this.getNumber(PrefKeys.SEED_VERSION, 0);
  }

  async setSeedVersion(version: number): Promise<boolean> {
    const ok: boolean = await this.putNumber(PrefKeys.SEED_VERSION, version);
    await this.flush();
    return ok;
  }
}

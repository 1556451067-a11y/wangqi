/** 场景模型（预设与自定义环境场景） */
import { EnvMetrics, envFromJson, envToJson } from './Env';

export class Scenario {
  id: string;
  name: string;
  description: string;
  icon: string;
  env: EnvMetrics;
  isPreset: boolean;
  createdAt: number;

  constructor(id: string = '', name: string = '', description: string = '', icon: string = 'ic_spark',
    env: EnvMetrics = EnvMetrics.safeDefault(), isPreset: boolean = false, createdAt: number = 0) {
    this.id = id;
    this.name = name;
    this.description = description;
    this.icon = icon;
    this.env = env;
    this.isPreset = isPreset;
    this.createdAt = createdAt;
  }

  clone(): Scenario {
    return new Scenario(this.id, this.name, this.description, this.icon, this.env.clone(),
      this.isPreset, this.createdAt);
  }
}

interface ScenarioJson {
  id: string;
  name: string;
  description: string;
  icon: string;
  env: string;
  isPreset: boolean;
  createdAt: number;
}

export function scenarioToJson(s: Scenario): string {
  const j: ScenarioJson = {
    id: s.id, name: s.name, description: s.description, icon: s.icon,
    env: envToJson(s.env), isPreset: s.isPreset, createdAt: s.createdAt
  };
  return JSON.stringify(j);
}

export function scenarioFromJson(text: string): Scenario | null {
  try {
    const j = JSON.parse(text) as ScenarioJson;
    const env = envFromJson(j.env);
    if (env === null) {
      return null;
    }
    return new Scenario(j.id, j.name, j.description, j.icon, env, j.isPreset === true,
      Number(j.createdAt));
  } catch (e) {
    return null;
  }
}

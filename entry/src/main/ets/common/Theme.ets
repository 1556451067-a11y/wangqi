/**
 * 全局视觉令牌 —— 深色/浅色双主题
 * 设计基调：HarmonyOS 原生深色 + 青绿能量色 + 玻璃拟态。
 * 所有页面禁止硬编码颜色，统一从这里取值。
 */

export class Palette {
  mode: string = 'dark';
  isDark: boolean = true;

  // 背景
  bgTop: string = '#050A13';
  bgBottom: string = '#0B1424';
  bgElevated: string = '#0E1A2C';

  // 表面 / 描边
  surface: string = 'rgba(255,255,255,0.055)';
  surfaceStrong: string = 'rgba(255,255,255,0.10)';
  surfaceActive: string = 'rgba(53,224,200,0.12)';
  stroke: string = 'rgba(255,255,255,0.10)';
  strokeStrong: string = 'rgba(255,255,255,0.20)';

  // 文字
  textPrimary: string = '#F2F6FF';
  textSecondary: string = 'rgba(242,246,255,0.66)';
  textTertiary: string = 'rgba(242,246,255,0.42)';
  textInverse: string = '#06121B';

  // 品牌色
  primary: string = '#35E0C8';
  primaryDeep: string = '#12B8A2';
  primarySoft: string = 'rgba(53,224,200,0.14)';
  secondary: string = '#7C8CFF';
  secondarySoft: string = 'rgba(124,140,255,0.14)';
  glow: string = 'rgba(53,224,200,0.35)';

  // 语义色
  success: string = '#4ADE80';
  successSoft: string = 'rgba(74,222,128,0.14)';
  warning: string = '#FFB55C';
  warningSoft: string = 'rgba(255,181,92,0.15)';
  danger: string = '#FF6B81';
  dangerSoft: string = 'rgba(255,107,129,0.15)';

  // 舒适度等级色
  levelExcellent: string = '#35E0C8';
  levelGood: string = '#7C8CFF';
  levelFair: string = '#FFB55C';
  levelPoor: string = '#FF6B81';

  // 图形
  track: string = 'rgba(255,255,255,0.08)';
  chartLine: string = '#35E0C8';
  chartFillTop: string = 'rgba(53,224,200,0.30)';
  chartFillBottom: string = 'rgba(53,224,200,0.00)';
  shadow: string = 'rgba(0,0,0,0.35)';
}

function makeDark(): Palette {
  return new Palette();
}

function makeLight(): Palette {
  const p = new Palette();
  p.mode = 'light';
  p.isDark = false;
  p.bgTop = '#F4F7FC';
  p.bgBottom = '#E7EDF8';
  p.bgElevated = '#FFFFFF';
  p.surface = 'rgba(255,255,255,0.78)';
  p.surfaceStrong = 'rgba(255,255,255,0.94)';
  p.surfaceActive = 'rgba(18,184,162,0.10)';
  p.stroke = 'rgba(14,26,44,0.08)';
  p.strokeStrong = 'rgba(14,26,44,0.16)';
  p.textPrimary = '#0E1A2C';
  p.textSecondary = 'rgba(14,26,44,0.66)';
  p.textTertiary = 'rgba(14,26,44,0.42)';
  p.textInverse = '#FFFFFF';
  p.primary = '#0FA895';
  p.primaryDeep = '#078575';
  p.primarySoft = 'rgba(15,168,149,0.12)';
  p.secondary = '#4C61E8';
  p.secondarySoft = 'rgba(76,97,232,0.12)';
  p.glow = 'rgba(15,168,149,0.28)';
  p.success = '#16A34A';
  p.successSoft = 'rgba(22,163,74,0.12)';
  p.warning = '#D97706';
  p.warningSoft = 'rgba(217,119,6,0.12)';
  p.danger = '#E11D48';
  p.dangerSoft = 'rgba(225,29,72,0.10)';
  p.levelExcellent = '#0FA895';
  p.levelGood = '#4C61E8';
  p.levelFair = '#D97706';
  p.levelPoor = '#E11D48';
  p.track = 'rgba(14,26,44,0.08)';
  p.chartLine = '#0FA895';
  p.chartFillTop = 'rgba(15,168,149,0.28)';
  p.chartFillBottom = 'rgba(15,168,149,0.00)';
  p.shadow = 'rgba(14,26,44,0.10)';
  return p;
}

const DARK: Palette = makeDark();
const LIGHT: Palette = makeLight();

export class AppTheme {
  static dark(): Palette {
    return DARK;
  }

  static light(): Palette {
    return LIGHT;
  }

  static of(mode: string): Palette {
    return mode === 'light' ? LIGHT : DARK;
  }
}

/** 尺寸、间距、圆角、字号、动效时长 */
export class Space {
  static readonly XS: number = 4;
  static readonly S: number = 8;
  static readonly M: number = 12;
  static readonly L: number = 16;
  static readonly XL: number = 20;
  static readonly XXL: number = 24;
  static readonly XXXL: number = 32;
  static readonly PAGE: number = 20;
  static readonly CARD_GAP: number = 12;
}

export class Radius {
  static readonly HERO: number = 28;
  static readonly CARD: number = 22;
  static readonly CHIP: number = 14;
  static readonly INPUT: number = 16;
  static readonly BUTTON: number = 18;
  static readonly PILL: number = 999;
}

export class FontS {
  static readonly DISPLAY: number = 34;
  static readonly H1: number = 26;
  static readonly H2: number = 20;
  static readonly H3: number = 17;
  static readonly BODY: number = 15;
  static readonly CAPTION: number = 13;
  static readonly MICRO: number = 11;
}

export class Motion {
  static readonly FAST: number = 180;
  static readonly NORMAL: number = 280;
  static readonly SLOW: number = 700;
  static readonly TRACE_STEP: number = 90;
}

/** 路由名 */
export class RouteName {
  static readonly RULE_EDITOR: string = 'ruleEditor';
}

/** 应用元信息（关于页、报告素材一致） */
export class AppMeta {
  static readonly NAME_CN: string = '栖居';
  static readonly NAME_EN: string = 'QIJU';
  static readonly SUBTITLE: string = '智能宿舍联动实验室';
  static readonly VERSION: string = 'v1.0.0';
  static readonly DORM: string = 'A-307 四人间';
  static readonly REPO_URL: string = 'https://github.com/1556451067-a11y/wangqi';
  static readonly GITHUB_USER: string = '1556451067-a11y';
  static readonly DEVECO: string = 'DevEco Studio 26.0.1.450';
  static readonly SDK: string = 'HarmonyOS SDK API 26';
  static readonly HYPIM: string = '@ohos/hypium 1.0.29';
}

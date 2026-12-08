import { AppMeta, AppTheme, FontS, Motion, Palette, Radius, Space } from '../common/Theme';
import { Fmt } from '../common/Formatters';
import { MetricType } from '../model/Env';
import { ExecutionPlan } from '../model/Rule';
import { Scenario } from '../model/Scenario';
import { AppStore } from '../viewmodel/AppStore';
import { Metrics } from '../core/Metrics';
import { GlassCard } from '../components/GlassCard';
import { SectionHeader } from '../components/SectionHeader';
import { EnvSlider } from '../components/EnvSlider';
import { DeviceCard } from '../components/DeviceCard';
import { MetricRing } from '../components/MetricRing';
import { StatusPill } from '../components/StatusPill';
import { iconByName } from '../components/Icons';
import { levelColor } from '../components/UiHelpers';

/**
 * 控制台（默认 Tab）：
 * 顶部品牌栏 → Hero 舒适度环 → 模拟环境面板 → 立即联动 → 设备网格 → 快捷场景。
 * 页面进入：opacity 0→1 + translateY 12→0。
 */
@ComponentV2
export struct HomeView {
  @Require @Param store: AppStore;
  @Param palette: Palette = AppTheme.dark();
  @Event onOpenDevice: (deviceId: string) => void;
  @Event onToggleDevice: (deviceId: string, on: boolean) => void;
  @Event onDeviceSlider: (deviceId: string, percent: number) => void;
  @Event onOpenTrace: (plan: ExecutionPlan) => void;
  @Event onToggleTheme: () => void;
  @Event onOpenAbout: () => void;
  @Local appearOpacity: number = 0;
  @Local appearOffset: number = 12;

  aboutToAppear(): void {
    animateTo({ duration: Motion.NORMAL, curve: Curve.EaseOut }, () => {
      this.appearOpacity = 1;
      this.appearOffset = 0;
    });
  }

  private hour(): number {
    return new Date().getHours();
  }

  private comfortScore(): number {
    return Metrics.comfortScore(this.store.env);
  }

  private levelText(): string {
    return Metrics.comfortLevel(this.comfortScore()).text;
  }

  private levelTone(): string {
    return levelColor(this.palette, Metrics.comfortLevel(this.comfortScore()).colorKey);
  }

  private levelToneKey(): string {
    const score = this.comfortScore();
    if (score >= 85) {
      return 'success';
    }
    if (score >= 70) {
      return 'primary';
    }
    if (score >= 55) {
      return 'warning';
    }
    return 'danger';
  }

  private enabledCount(): number {
    let count = 0;
    for (let i = 0; i < this.store.rules.length; i++) {
      if (this.store.rules[i].enabled) {
        count++;
      }
    }
    return count;
  }

  private thresholdsFor(metric: MetricType): number[] {
    const result: number[] = [];
    for (let i = 0; i < this.store.rules.length; i++) {
      const conditions = this.store.rules[i].conditions;
      for (let j = 0; j < conditions.length; j++) {
        if (conditions[j].metric === metric) {
          const value = conditions[j].value;
          let exists = false;
          for (let k = 0; k < result.length; k++) {
            if (result[k] === value) {
              exists = true;
            }
          }
          if (!exists) {
            result.push(value);
          }
        }
      }
    }
    return result;
  }

  private presetScenarios(): Scenario[] {
    const result: Scenario[] = [];
    for (let i = 0; i < this.store.scenarios.length; i++) {
      if (this.store.scenarios[i].isPreset) {
        result.push(this.store.scenarios[i]);
      }
    }
    return result;
  }

  private async runNow(): Promise<void> {
    const plan: ExecutionPlan = await this.store.runLinkage();
    this.onOpenTrace(plan);
  }

  private async loadScenarioChip(scenario: Scenario): Promise<void> {
    await this.store.loadScenario(scenario);
    this.store.showToast('已载入场景：' + scenario.name);
  }

  @Builder
  HeaderBar() {
    Row({ space: Space.M }) {
      Column({ space: Space.XS }) {
        Row({ space: Space.S }) {
          Image($r('app.media.ic_leaf'))
            .width(20)
            .height(20)
            .fillColor(this.palette.primary)
          Text('栖居 QIJU')
            .fontSize(FontS.H2)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.palette.textPrimary)
        }
        .alignItems(VerticalAlign.Center)
        Text(AppMeta.DORM + ' · ' + AppMeta.SUBTITLE)
          .fontSize(FontS.MICRO)
          .fontColor(this.palette.textTertiary)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      Column() {
        Image(this.store.themeMode === 'light' ? $r('app.media.ic_moon') : $r('app.media.ic_sun'))
          .width(18)
          .height(18)
          .fillColor(this.palette.textSecondary)
      }
      .width(40)
      .height(40)
      .borderRadius(Radius.PILL)
      .backgroundColor(this.palette.surface)
      .border({ width: 1, color: this.palette.stroke })
      .justifyContent(FlexAlign.Center)
      .onClick(() => {
        this.onToggleTheme();
      })

      Column() {
        Image($r('app.media.ic_settings'))
          .width(18)
          .height(18)
          .fillColor(this.palette.textSecondary)
      }
      .width(40)
      .height(40)
      .borderRadius(Radius.PILL)
      .backgroundColor(this.palette.surface)
      .border({ width: 1, color: this.palette.stroke })
      .justifyContent(FlexAlign.Center)
      .onClick(() => {
        this.onOpenAbout();
      })
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  HeroCard() {
    GlassCard({
      palette: this.palette,
      contentPadding: Space.XL,
      radius: Radius.HERO,
      tinted: this.palette.isDark,
      active: false,
      onTap: () => {
      }
    }) {
      Row({ space: Space.M }) {
        Column({ space: Space.S }) {
          Text(Fmt.greeting(this.hour()))
            .fontSize(FontS.H1)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.palette.textPrimary)
          Text(Metrics.summaryText(this.store.env, this.store.rules))
            .fontSize(FontS.CAPTION)
            .fontColor(this.palette.textSecondary)
            .maxLines(2)
          Row({ space: Space.S }) {
            StatusPill({
              palette: this.palette,
              text: '启用 ' + this.enabledCount().toString() + ' 条',
              tone: 'primary',
              dot: true
            })
            StatusPill({
              palette: this.palette,
              text: this.levelText(),
              tone: this.levelToneKey(),
              dot: true
            })
          }
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        MetricRing({
          palette: this.palette,
          score: this.comfortScore(),
          levelText: this.levelText(),
          levelColor: this.levelTone(),
          ringSize: 110,
          thickness: 9
        })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
    }
  }

  @Builder
  EnvPanel() {
    GlassCard({
      palette: this.palette,
      contentPadding: Space.XL,
      radius: Radius.CARD,
      tinted: false,
      active: false,
      onTap: () => {
      }
    }) {
      Column({ space: Space.L }) {
        SectionHeader({
          palette: this.palette,
          title: '模拟环境',
          subtitle: '手动调节，用于演练联动；数值会实时快照给规则引擎',
          actionText: '',
          onAction: () => {
          }
        })
        Column({ space: Space.M }) {
          EnvSlider({
            palette: this.palette,
            metric: MetricType.TEMPERATURE,
            value: this.store.env.temperature,
            thresholds: this.thresholdsFor(MetricType.TEMPERATURE),
            onChanged: (value: number) => {
              this.store.setMetric(MetricType.TEMPERATURE, value);
            }
          })
          EnvSlider({
            palette: this.palette,
            metric: MetricType.HUMIDITY,
            value: this.store.env.humidity,
            thresholds: this.thresholdsFor(MetricType.HUMIDITY),
            onChanged: (value: number) => {
              this.store.setMetric(MetricType.HUMIDITY, value);
            }
          })
          EnvSlider({
            palette: this.palette,
            metric: MetricType.LUX,
            value: this.store.env.lux,
            thresholds: this.thresholdsFor(MetricType.LUX),
            onChanged: (value: number) => {
              this.store.setMetric(MetricType.LUX, value);
            }
          })
          EnvSlider({
            palette: this.palette,
            metric: MetricType.PM25,
            value: this.store.env.pm25,
            thresholds: this.thresholdsFor(MetricType.PM25),
            onChanged: (value: number) => {
              this.store.setMetric(MetricType.PM25, value);
            }
          })
        }
        .width('100%')
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
  }

  @Builder
  LinkageButton() {
    Button({ type: ButtonType.Normal, stateEffect: true }) {
      Row({ space: Space.S }) {
        if (this.store.running) {
          LoadingProgress()
            .width(20)
            .height(20)
            .color(this.palette.textInverse)
        } else {
          Image($r('app.media.ic_play'))
            .width(18)
            .height(18)
            .fillColor(this.palette.textInverse)
        }
        Text(this.store.running ? '正在联动…' : '立即联动')
          .fontSize(FontS.BODY)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.palette.textInverse)
      }
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .height(52)
    .borderRadius(Radius.BUTTON)
    .linearGradient({
      angle: 90,
      colors: [[this.palette.primaryDeep, 0.0], [this.palette.primary, 1.0]]
    })
    .shadow({ radius: 24, color: this.palette.glow, offsetY: 10 })
    .enabled(!this.store.running)
    .onClick(() => {
      this.runNow();
    })
  }

  @Builder
  DeviceGrid() {
    Column({ space: Space.M }) {
      SectionHeader({
        palette: this.palette,
        title: '设备',
        subtitle: '共 ' + this.store.devices.length.toString() + ' 台 · 点击卡片精细控制',
        actionText: '',
        onAction: () => {
        }
      })
      Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
        Column() {
          if (this.store.devices.length > 0) {
            DeviceCard({
              palette: this.palette,
              device: this.store.devices[0],
              onOpen: () => {
                this.onOpenDevice(this.store.devices[0].id);
              },
              onTogglePower: (on: boolean) => {
                this.onToggleDevice(this.store.devices[0].id, on);
              },
              onSliderPercent: (value: number) => {
                this.onDeviceSlider(this.store.devices[0].id, value);
              }
            })
          }
        }
        .width('48.5%')
        .margin({ bottom: Space.CARD_GAP })

        Column() {
          if (this.store.devices.length > 1) {
            DeviceCard({
              palette: this.palette,
              device: this.store.devices[1],
              onOpen: () => {
                this.onOpenDevice(this.store.devices[1].id);
              },
              onTogglePower: (on: boolean) => {
                this.onToggleDevice(this.store.devices[1].id, on);
              },
              onSliderPercent: (value: number) => {
                this.onDeviceSlider(this.store.devices[1].id, value);
              }
            })
          }
        }
        .width('48.5%')
        .margin({ bottom: Space.CARD_GAP })

        Column() {
          if (this.store.devices.length > 2) {
            DeviceCard({
              palette: this.palette,
              device: this.store.devices[2],
              onOpen: () => {
                this.onOpenDevice(this.store.devices[2].id);
              },
              onTogglePower: (on: boolean) => {
                this.onToggleDevice(this.store.devices[2].id, on);
              },
              onSliderPercent: (value: number) => {
                this.onDeviceSlider(this.store.devices[2].id, value);
              }
            })
          }
        }
        .width('48.5%')
        .margin({ bottom: Space.CARD_GAP })

        Column() {
          if (this.store.devices.length > 3) {
            DeviceCard({
              palette: this.palette,
              device: this.store.devices[3],
              onOpen: () => {
                this.onOpenDevice(this.store.devices[3].id);
              },
              onTogglePower: (on: boolean) => {
                this.onToggleDevice(this.store.devices[3].id, on);
              },
              onSliderPercent: (value: number) => {
                this.onDeviceSlider(this.store.devices[3].id, value);
              }
            })
          }
        }
        .width('48.5%')
        .margin({ bottom: Space.CARD_GAP })

        Column() {
          if (this.store.devices.length > 4) {
            DeviceCard({
              palette: this.palette,
              device: this.store.devices[4],
              onOpen: () => {
                this.onOpenDevice(this.store.devices[4].id);
              },
              onTogglePower: (on: boolean) => {
                this.onToggleDevice(this.store.devices[4].id, on);
              },
              onSliderPercent: (value: number) => {
                this.onDeviceSlider(this.store.devices[4].id, value);
              }
            })
          }
        }
        .width('48.5%')
        .margin({ bottom: Space.CARD_GAP })
      }
      .width('100%')
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  QuickScenarios() {
    Column({ space: Space.M }) {
      SectionHeader({
        palette: this.palette,
        title: '快捷场景',
        subtitle: '点击载入环境（不执行联动）',
        actionText: '',
        onAction: () => {
        }
      })
      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(this.presetScenarios(), (scenario: Scenario) => {
          Row({ space: Space.S }) {
            Image(iconByName(scenario.icon))
              .width(16)
              .height(16)
              .fillColor(this.palette.primary)
            Text(scenario.name)
              .fontSize(FontS.CAPTION)
              .fontColor(this.palette.textPrimary)
          }
          .padding({ left: Space.M, right: Space.M, top: Space.S, bottom: Space.S })
          .borderRadius(Radius.PILL)
          .backgroundColor(this.store.activeScenarioId === scenario.id
            ? this.palette.primarySoft : this.palette.surface)
          .border({
            width: 1,
            color: this.store.activeScenarioId === scenario.id
              ? this.palette.primary : this.palette.stroke
          })
          .margin(Space.XS)
          .onClick(() => {
            this.loadScenarioChip(scenario);
          })
        }, (scenario: Scenario) => scenario.id + (this.store.activeScenarioId === scenario.id ? '_a' : '_n'))
      }
      .width('100%')
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    Column() {
      this.HeaderBar()
      Scroll() {
        Column({ space: Space.XL }) {
          this.HeroCard()
          this.EnvPanel()
          this.LinkageButton()
          this.DeviceGrid()
          this.QuickScenarios()
          Text('栖居 QIJU · ' + AppMeta.VERSION)
            .fontSize(FontS.MICRO)
            .fontColor(this.palette.textTertiary)
            .width('100%')
            .textAlign(TextAlign.Center)
            .padding({ bottom: Space.XL })
        }
        .width('100%')
        .padding({ left: Space.PAGE, right: Space.PAGE, top: Space.L })
      }
      .layoutWeight(1)
      .width('100%')
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
    }
    .width('100%')
    .height('100%')
    .opacity(this.appearOpacity)
    .translate({ y: this.appearOffset })
    .transition(TransitionEffect.OPACITY.combine(TransitionEffect.translate({ y: 12 })))
  }
}

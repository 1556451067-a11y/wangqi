import { AppMeta, AppTheme, FontS, Motion, Palette, Radius, Space } from '../common/Theme';
import { Fmt } from '../common/Formatters';
import { AppStats, AppStore } from '../viewmodel/AppStore';
import { GlassCard } from '../components/GlassCard';
import { SectionHeader } from '../components/SectionHeader';
import { Segmented } from '../components/Segmented';
import { ConfirmAction, ConfirmRequest } from '../components/ConfirmDialog';

/** 统计单元格（独立组件，保证 @Param 更新可靠） */
@ComponentV2
struct StatCell {
  @Param palette: Palette = AppTheme.dark();
  @Param value: string = '';
  @Param label: string = '';
  @Param accent: string = AppTheme.dark().primary;

  build() {
    Column({ space: Space.XS }) {
      Text(this.value)
        .fontSize(FontS.H2)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.accent)
      Text(this.label)
        .fontSize(FontS.MICRO)
        .fontColor(this.palette.textTertiary)
    }
    .alignItems(HorizontalAlign.Center)
    .layoutWeight(1)
  }
}

/** 键值信息行（独立组件） */
@ComponentV2
struct InfoRow {
  @Param palette: Palette = AppTheme.dark();
  @Param label: string = '';
  @Param value: string = '';

  build() {
    Row({ space: Space.M }) {
      Text(this.label)
        .fontSize(FontS.CAPTION)
        .fontColor(this.palette.textSecondary)
        .layoutWeight(1)
      Text(this.value)
        .fontSize(FontS.MICRO)
        .fontColor(this.palette.textPrimary)
        .maxLines(2)
        .textAlign(TextAlign.End)
        .constraintSize({ maxWidth: '62%' })
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
  }
}
/**
 * 关于 / 设置：品牌区、数据统计、持久化信息、外观（深浅主题）、开发环境、危险区、仓库信息。
 */
@ComponentV2
export struct AboutView {
  @Require @Param store: AppStore;
  @Param palette: Palette = AppTheme.dark();
  @Event onAskConfirm: (request: ConfirmRequest) => void;
  @Event onToggleTheme: () => void;
  @Local appearOpacity: number = 0;
  @Local appearOffset: number = 12;

  private themeLabels: string[] = ['深色', '浅色'];

  aboutToAppear(): void {
    animateTo({ duration: Motion.NORMAL, curve: Curve.EaseOut }, () => {
      this.appearOpacity = 1;
      this.appearOffset = 0;
    });
  }

  private stats(): AppStats {
    return this.store.stats();
  }

  private themeIndex(): number {
    return this.store.themeMode === 'light' ? 1 : 0;
  }

  private switchTheme(index: number): void {
    const target: string = index === 1 ? 'light' : 'dark';
    if (target !== this.store.themeMode) {
      this.onToggleTheme();
    }
  }

  private askReset(): void {
    this.onAskConfirm(new ConfirmRequest('重置全部数据',
      '将清空规则、设备状态、场景与执行日志，并重新播种默认数据；主题与最近环境同样恢复默认。此操作不可恢复。',
      '重置全部', true, ConfirmAction.RESET_ALL, ''));
  }


  @Builder
  BrandCard() {
    GlassCard({
      palette: this.palette,
      contentPadding: Space.XL,
      radius: Radius.HERO,
      tinted: this.palette.isDark,
      active: false,
      onTap: () => {
      }
    }) {
      Column({ space: Space.M }) {
        Row({ space: Space.L }) {
          Image($r('app.media.startIcon'))
            .width(60)
            .height(60)
            .borderRadius(Radius.CHIP)
            .border({ width: 1, color: this.palette.stroke })
          Column({ space: Space.XS }) {
            Row({ space: Space.S }) {
              Text('栖居 QIJU')
                .fontSize(FontS.H2)
                .fontWeight(FontWeight.Bold)
                .fontColor(this.palette.textPrimary)
              Text(AppMeta.VERSION)
                .fontSize(FontS.MICRO)
                .fontColor(this.palette.primary)
                .padding({ left: Space.S, right: Space.S, top: 1, bottom: 1 })
                .borderRadius(Radius.PILL)
                .backgroundColor(this.palette.primarySoft)
            }
            .alignItems(VerticalAlign.Center)
            Text(AppMeta.SUBTITLE)
              .fontSize(FontS.CAPTION)
              .fontColor(this.palette.textSecondary)
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        Text('把宿舍的温度、湿度、光照、空气变成可编排的自动化，让「条件满足时设备自动动作」可视、可测、可回溯。')
          .fontSize(FontS.MICRO)
          .fontColor(this.palette.textTertiary)
          .lineHeight(18)
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
  }

  @Builder
  StatsCard() {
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
          title: '数据统计',
          subtitle: '当前应用内的实时数据量',
          actionText: '',
          onAction: () => {
          }
        })
        Row() {
          StatCell({ palette: this.palette, value: this.stats().ruleCount.toString(), label: '规则', accent: this.palette.primary })
          StatCell({ palette: this.palette, value: this.stats().enabledRuleCount.toString(), label: '已启用', accent: this.palette.success })
          StatCell({ palette: this.palette, value: this.stats().logCount.toString(), label: '执行日志', accent: this.palette.secondary })
          StatCell({ palette: this.palette, value: this.stats().scenarioCount.toString(), label: '场景', accent: this.palette.warning })
          StatCell({ palette: this.palette, value: this.stats().launchCount.toString(), label: '启动次数', accent: this.palette.textPrimary })
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
  }

  @Builder
  PersistenceCard() {
    GlassCard({
      palette: this.palette,
      contentPadding: Space.XL,
      radius: Radius.CARD,
      tinted: false,
      active: false,
      onTap: () => {
      }
    }) {
      Column({ space: Space.M }) {
        Row({ space: Space.S }) {
          Image($r('app.media.ic_database'))
            .width(16)
            .height(16)
            .fillColor(this.palette.primary)
          Text('持久化信息')
            .fontSize(FontS.H3)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.palette.textPrimary)
        }
        .alignItems(VerticalAlign.Center)

        InfoRow({ palette: this.palette, label: '关系型数据库', value: 'qiju.db（v1 · S1）' })
        InfoRow({ palette: this.palette, label: '数据表', value: 'rule / device_state / trigger_log / scenario' })
        InfoRow({ palette: this.palette, label: 'Preferences', value: 'qiju_prefs · theme_mode / launch_count / seed_version / last_env / last_scenario_id / last_saved_at' })
        InfoRow({ palette: this.palette, label: '最近保存', value: Fmt.timeFull(this.store.settings.lastSavedAt) })
        InfoRow({ palette: this.palette, label: '种子版本', value: 'v' + this.store.settings.seedVersion.toString() })
        if (this.store.dbError.length > 0) {
          Row({ space: Space.XS }) {
            Image($r('app.media.ic_warning'))
              .width(12)
              .height(12)
              .fillColor(this.palette.warning)
            Text('数据库异常，已降级为内存数据：' + this.store.dbError)
              .fontSize(FontS.MICRO)
              .fontColor(this.palette.warning)
              .layoutWeight(1)
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)
        }
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
  }

  @Builder
  AppearanceCard() {
    GlassCard({
      palette: this.palette,
      contentPadding: Space.XL,
      radius: Radius.CARD,
      tinted: false,
      active: false,
      onTap: () => {
      }
    }) {
      Column({ space: Space.M }) {
        Row({ space: Space.S }) {
          Image($r('app.media.ic_spark'))
            .width(16)
            .height(16)
            .fillColor(this.palette.secondary)
          Text('外观')
            .fontSize(FontS.H3)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.palette.textPrimary)
          Text('即时切换，全页面立即生效')
            .fontSize(FontS.MICRO)
            .fontColor(this.palette.textTertiary)
            .layoutWeight(1)
            .textAlign(TextAlign.End)
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
        Segmented({
          palette: this.palette,
          options: this.themeLabels,
          selectedIndex: this.themeIndex(),
          onSelect: (index: number) => {
            this.switchTheme(index);
          }
        })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
  }

  @Builder
  DevEnvCard() {
    GlassCard({
      palette: this.palette,
      contentPadding: Space.XL,
      radius: Radius.CARD,
      tinted: false,
      active: false,
      onTap: () => {
      }
    }) {
      Column({ space: Space.M }) {
        Row({ space: Space.S }) {
          Image($r('app.media.ic_device'))
            .width(16)
            .height(16)
            .fillColor(this.palette.secondary)
          Text('开发环境')
            .fontSize(FontS.H3)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.palette.textPrimary)
        }
        .alignItems(VerticalAlign.Center)
        InfoRow({ palette: this.palette, label: 'IDE', value: AppMeta.DEVECO })
        InfoRow({ palette: this.palette, label: 'SDK', value: AppMeta.SDK })
        InfoRow({ palette: this.palette, label: '测试框架', value: AppMeta.HYPIM })
        InfoRow({ palette: this.palette, label: 'Bundle', value: 'com.qiju.habitat' })
        InfoRow({ palette: this.palette, label: '状态管理', value: 'ArkUI V2（@ObservedV2 / @Trace / @ComponentV2）' })
        InfoRow({ palette: this.palette, label: '技术亮点', value: 'Navigation 路由 / Canvas 动效 / RDB + Preferences' })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
  }

  @Builder
  ResetCard() {
    GlassCard({
      palette: this.palette,
      contentPadding: Space.XL,
      radius: Radius.CARD,
      tinted: false,
      active: false,
      onTap: () => {
      }
    }) {
      Column({ space: Space.M }) {
        Row({ space: Space.S }) {
          Image($r('app.media.ic_warning'))
            .width(16)
            .height(16)
            .fillColor(this.palette.danger)
          Text('危险区')
            .fontSize(FontS.H3)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.palette.danger)
        }
        .alignItems(VerticalAlign.Center)
        Text('重置会清空全部规则、日志、场景与设备状态，并恢复默认种子数据。')
          .fontSize(FontS.MICRO)
          .fontColor(this.palette.textTertiary)
        Button('重置全部数据', { type: ButtonType.Normal, stateEffect: true })
          .fontSize(FontS.BODY)
          .fontColor(this.palette.danger)
          .backgroundColor(this.palette.dangerSoft)
          .border({ width: 1, color: this.palette.danger })
          .borderRadius(Radius.BUTTON)
          .height(44)
          .width('100%')
          .onClick(() => {
            this.askReset();
          })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
  }

  build() {
    Column() {
      Column({ space: Space.XL }) {
        Row({ space: Space.M }) {
          Column({ space: Space.XS }) {
            Text('关于')
              .fontSize(FontS.H1)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.palette.textPrimary)
            Text('栖居 · 智能宿舍联动实验室')
              .fontSize(FontS.MICRO)
              .fontColor(this.palette.textTertiary)
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)
        }
        .width('100%')
        .padding({ top: Space.L })

        Scroll() {
          Column({ space: Space.L }) {
            this.BrandCard()
            this.StatsCard()
            this.PersistenceCard()
            this.AppearanceCard()
            this.DevEnvCard()
            this.ResetCard()

            Column({ space: Space.XS }) {
              Text('GitHub · ' + AppMeta.GITHUB_USER)
                .fontSize(FontS.MICRO)
                .fontColor(this.palette.textSecondary)
              Text(AppMeta.REPO_URL)
                .fontSize(FontS.MICRO)
                .fontColor(this.palette.textTertiary)
              Text('独立完成 · 刘保罗 · 20230313208')
                .fontSize(FontS.MICRO)
                .fontColor(this.palette.textTertiary)
            }
            .width('100%')
            .alignItems(HorizontalAlign.Center)
            .padding({ top: Space.M, bottom: Space.XXL })
          }
          .width('100%')
        }
        .layoutWeight(1)
        .width('100%')
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)
      }
      .width('100%')
      .height('100%')
      .padding({ left: Space.PAGE, right: Space.PAGE })
      .opacity(this.appearOpacity)
      .translate({ y: this.appearOffset })
    }
    .width('100%')
    .height('100%')
    .transition(TransitionEffect.OPACITY.combine(TransitionEffect.translate({ y: 12 })))
  }
}

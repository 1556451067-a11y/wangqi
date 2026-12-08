import { AppTheme, FontS, Palette, Radius, Space } from '../common/Theme';
import { Fmt } from '../common/Formatters';
import { MatchMode, Rule } from '../model/Rule';
import { StatusPill } from './StatusPill';

/**
 * 规则卡片：优先级徽标 + 名称 + 条件/动作摘要 + 触发统计 + 启停 Toggle + 编辑/删除。
 * 停用规则整体降透明度，但交互保持可用。
 */
@ComponentV2
export struct RuleCard {
  @Param palette: Palette = AppTheme.dark();
  @Param rule: Rule = new Rule();
  @Param actionSummary: string = '';
  @Event onToggle: (enabled: boolean) => void;
  @Event onEdit: () => void;
  @Event onDelete: () => void;

  private priorityTone(): string {
    return this.rule.priority >= 8 ? 'warning' : 'primary';
  }

  private modeText(): string {
    return this.rule.matchMode === MatchMode.ANY ? '任一满足 ANY' : '全部满足 ALL';
  }

  private triggerText(): string {
    const now = Date.now();
    return '触发 ' + this.rule.triggerCount.toString() + ' 次 · ' +
      Fmt.relativeTime(this.rule.lastTriggeredAt, now);
  }

  build() {
    Column({ space: Space.M }) {
      Row({ space: Space.M }) {
        Column({ space: 0 }) {
          Text('P' + this.rule.priority.toString())
            .fontSize(FontS.H3)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.rule.priority >= 8 ? this.palette.warning : this.palette.primary)
        }
        .width(44)
        .height(44)
        .borderRadius(Radius.CHIP)
        .backgroundColor(this.rule.priority >= 8 ? this.palette.warningSoft : this.palette.primarySoft)
        .justifyContent(FlexAlign.Center)

        Column({ space: Space.XS }) {
          Row({ space: Space.S }) {
            Text(this.rule.name)
              .fontSize(FontS.H3)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.palette.textPrimary)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .layoutWeight(1)
            StatusPill({
              palette: this.palette,
              text: this.getModeShort(),
              tone: 'neutral'
            })
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)

          Text(this.modeText())
            .fontSize(FontS.MICRO)
            .fontColor(this.palette.textTertiary)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Toggle({ type: ToggleType.Switch, isOn: this.rule.enabled })
          .selectedColor(this.palette.primary)
          .switchPointColor(this.palette.textInverse)
          .onChange((isOn: boolean) => {
            this.onToggle(isOn);
          })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Column({ space: Space.XS }) {
        Row({ space: Space.XS }) {
          Text('条件')
            .fontSize(FontS.MICRO)
            .fontColor(this.palette.textTertiary)
            .width(28)
          Text(Fmt.conditionSummary(this.rule))
            .fontSize(FontS.CAPTION)
            .fontColor(this.palette.textSecondary)
            .layoutWeight(1)
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .width('100%')
        .alignItems(VerticalAlign.Top)

        Row({ space: Space.XS }) {
          Text('动作')
            .fontSize(FontS.MICRO)
            .fontColor(this.palette.textTertiary)
            .width(28)
          Text(this.actionSummary.length > 0 ? this.actionSummary : Fmt.actionSummary(this.rule))
            .fontSize(FontS.CAPTION)
            .fontColor(this.palette.textPrimary)
            .layoutWeight(1)
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .width('100%')
        .alignItems(VerticalAlign.Top)
      }
      .width('100%')

      Row({ space: Space.S }) {
        Image($r('app.media.ic_timer'))
          .width(12)
          .height(12)
          .fillColor(this.palette.textTertiary)
        Text(this.triggerText())
          .fontSize(FontS.MICRO)
          .fontColor(this.palette.textTertiary)
          .layoutWeight(1)

        Row({ space: Space.XS }) {
          Column() {
            Image($r('app.media.ic_edit'))
              .width(16)
              .height(16)
              .fillColor(this.palette.textSecondary)
          }
          .width(40)
          .height(40)
          .borderRadius(Radius.PILL)
          .backgroundColor(this.palette.surfaceStrong)
          .justifyContent(FlexAlign.Center)
          .onClick(() => {
            this.onEdit();
          })

          Column() {
            Image($r('app.media.ic_trash'))
              .width(16)
              .height(16)
              .fillColor(this.palette.danger)
          }
          .width(40)
          .height(40)
          .borderRadius(Radius.PILL)
          .backgroundColor(this.palette.dangerSoft)
          .justifyContent(FlexAlign.Center)
          .onClick(() => {
            this.onDelete();
          })
        }
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .padding(Space.L)
    .borderRadius(Radius.CARD)
    .backgroundColor(this.palette.surface)
    .border({ width: 1, color: this.palette.stroke })
    .backdropBlur(20)
    .opacity(this.rule.enabled ? 1 : 0.6)
  }

  private getModeShort(): string {
    return this.rule.matchMode === MatchMode.ANY ? 'ANY' : 'ALL';
  }
}

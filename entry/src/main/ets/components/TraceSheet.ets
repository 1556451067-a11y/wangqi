import { AppTheme, FontS, Motion, Palette, Radius, Space } from '../common/Theme';
import { Fmt } from '../common/Formatters';
import { ActionStep, ConditionEval, Conflict, DeviceChange, ExecutionPlan, MatchedRule } from '../model/Rule';
import { SectionHeader } from './SectionHeader';
import { StatusPill } from './StatusPill';
import { actionStepText, changeText, conditionEvalText, conflictSummary } from './UiHelpers';

/**
 * 联动执行轨迹底部弹层：
 * ① 命中规则（条件逐条 ✓）② 执行顺序（before→after，覆盖项橙色）③ 冲突裁决 ④ 设备变化。
 * 动效：每一步延迟 90ms 依次出现（setTimeout 递增 visibleSteps + animateTo）。
 */
@ComponentV2
export struct TraceSheet {
  @Param palette: Palette = AppTheme.dark();
  @Param plan: ExecutionPlan = new ExecutionPlan();
  @Local visibleSteps: number = 0;
  @Event onClose: () => void;

  private timers: number[] = [];

  aboutToAppear(): void {
    this.scheduleStep(1);
  }

  aboutToDisappear(): void {
    for (let i = 0; i < this.timers.length; i++) {
      clearTimeout(this.timers[i]);
    }
    this.timers = [];
  }

  private scheduleStep(step: number): void {
    const id = setTimeout(() => {
      animateTo({ duration: Motion.NORMAL, curve: Curve.EaseOut }, () => {
        this.visibleSteps = step;
      });
      if (step < 4) {
        this.scheduleStep(step + 1);
      }
    }, Motion.TRACE_STEP);
    this.timers.push(id);
  }

  private durationText(): string {
    return Math.max(1, this.plan.durationMs).toString() + 'ms';
  }

  @Builder
  SectionShell() {
    Text('')
      .width('100%')
      .height(1)
      .backgroundColor(this.palette.stroke)
  }

  @Builder
  MatchedSection() {
    Column({ space: Space.M }) {
      SectionHeader({
        palette: this.palette,
        title: '命中的规则',
        subtitle: '按优先级与创建时间排序，顺序即执行顺序',
        actionText: '',
        onAction: () => {
        }
      })
      Column({ space: Space.S }) {
        ForEach(this.plan.matched, (item: MatchedRule) => {
          Column({ space: Space.XS }) {
            Row({ space: Space.S }) {
              Text(item.order.toString())
                .fontSize(FontS.MICRO)
                .fontColor(this.palette.textInverse)
                .textAlign(TextAlign.Center)
                .width(18)
                .height(18)
                .borderRadius(Radius.PILL)
                .backgroundColor(this.palette.primary)
              Text(item.ruleName)
                .fontSize(FontS.BODY)
                .fontWeight(FontWeight.Medium)
                .fontColor(this.palette.textPrimary)
                .layoutWeight(1)
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
              if (item.priority > 0) {
                StatusPill({
                  palette: this.palette,
                  text: 'P' + item.priority.toString(),
                  tone: 'primary'
                })
              }
            }
            .width('100%')
            .alignItems(VerticalAlign.Center)

            if (item.conditions.length === 0) {
              Text('条件明细已归档（来自历史日志）')
                .fontSize(FontS.MICRO)
                .fontColor(this.palette.textTertiary)
                .padding({ left: Space.XXL })
            } else {
              Column({ space: Space.XS }) {
                ForEach(item.conditions, (cond: ConditionEval) => {
                  Row({ space: Space.XS }) {
                    Image(cond.satisfied ? $r('app.media.ic_check') : $r('app.media.ic_warning'))
                      .width(12)
                      .height(12)
                      .fillColor(cond.satisfied ? this.palette.success : this.palette.warning)
                    Text(conditionEvalText(cond))
                      .fontSize(FontS.MICRO)
                      .fontColor(cond.satisfied ? this.palette.textSecondary : this.palette.warning)
                      .layoutWeight(1)
                      .maxLines(2)
                  }
                  .width('100%')
                  .alignItems(VerticalAlign.Center)
                }, (cond: ConditionEval, index: number) => item.ruleId + '_c_' + index.toString())
              }
              .width('100%')
              .alignItems(HorizontalAlign.Start)
              .padding({ left: Space.XXL })
            }
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
        }, (item: MatchedRule) => item.ruleId + '_m')
      }
      .width('100%')
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .transition(TransitionEffect.OPACITY.combine(TransitionEffect.translate({ y: 10 })))
  }

  @Builder
  ActionsSection() {
    Column({ space: Space.M }) {
      this.SectionShell()
      SectionHeader({
        palette: this.palette,
        title: '执行顺序',
        subtitle: '共 ' + this.plan.actions.length.toString() + ' 个动作，覆盖项以橙色标注',
        actionText: '',
        onAction: () => {
        }
      })
      if (this.plan.actions.length === 0) {
        Text('本次没有可执行的动作')
          .fontSize(FontS.CAPTION)
          .fontColor(this.palette.textTertiary)
      } else {
        Column({ space: Space.S }) {
          ForEach(this.plan.actions, (item: ActionStep) => {
            Row({ space: Space.S }) {
              Text(item.order.toString())
                .fontSize(FontS.MICRO)
                .fontColor(this.palette.textTertiary)
                .width(18)
                .textAlign(TextAlign.Center)
              Column({ space: Space.XS }) {
                Text(item.ruleName + ' → ' + actionStepText(item))
                  .fontSize(FontS.CAPTION)
                  .fontColor(item.overridden ? this.palette.warning : this.palette.textSecondary)
                  .maxLines(2)
                if (item.overridden) {
                  Text(item.note)
                    .fontSize(FontS.MICRO)
                    .fontColor(this.palette.warning)
                }
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)
              if (item.overridden) {
                StatusPill({
                  palette: this.palette,
                  text: '已覆盖',
                  tone: 'warning'
                })
              } else {
                Image($r('app.media.ic_check'))
                  .width(14)
                  .height(14)
                  .fillColor(this.palette.success)
              }
            }
            .width('100%')
            .alignItems(VerticalAlign.Center)
          }, (item: ActionStep, index: number) => item.ruleId + '_a_' + index.toString())
        }
        .width('100%')
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .transition(TransitionEffect.OPACITY.combine(TransitionEffect.translate({ y: 10 })))
  }

  @Builder
  ConflictsSection() {
    Column({ space: Space.M }) {
      this.SectionShell()
      SectionHeader({
        palette: this.palette,
        title: '冲突裁决',
        subtitle: '同设备同属性被多条规则写入时按优先级裁决',
        actionText: '',
        onAction: () => {
        }
      })
      if (this.plan.conflicts.length === 0) {
        Row({ space: Space.S }) {
          Image($r('app.media.ic_check'))
            .width(14)
            .height(14)
            .fillColor(this.palette.success)
          Text('本次执行未发现规则冲突')
            .fontSize(FontS.CAPTION)
            .fontColor(this.palette.textSecondary)
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
      } else {
        Column({ space: Space.S }) {
          ForEach(this.plan.conflicts, (item: Conflict) => {
            Column({ space: Space.XS }) {
              Row({ space: Space.S }) {
                Image($r('app.media.ic_warning'))
                  .width(14)
                  .height(14)
                  .fillColor(this.palette.warning)
                Text(conflictSummary(item))
                  .fontSize(FontS.CAPTION)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(this.palette.warning)
                  .layoutWeight(1)
              }
              .width('100%')
              .alignItems(VerticalAlign.Center)
              if (item.values.length > 0) {
                Text('取值变化：' + item.values)
                  .fontSize(FontS.MICRO)
                  .fontColor(this.palette.textSecondary)
              }
              Text(item.reason)
                .fontSize(FontS.MICRO)
                .fontColor(this.palette.textTertiary)
            }
            .width('100%')
            .alignItems(HorizontalAlign.Start)
            .padding(Space.M)
            .borderRadius(Radius.INPUT)
            .backgroundColor(this.palette.warningSoft)
            .border({ width: 1, color: this.palette.warning })
          }, (item: Conflict, index: number) => item.deviceId + '_cf_' + index.toString())
        }
        .width('100%')
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .transition(TransitionEffect.OPACITY.combine(TransitionEffect.translate({ y: 10 })))
  }

  @Builder
  ChangesSection() {
    Column({ space: Space.M }) {
      this.SectionShell()
      SectionHeader({
        palette: this.palette,
        title: '设备变化',
        subtitle: '最终生效值汇总',
        actionText: '',
        onAction: () => {
        }
      })
      if (this.plan.changes.length === 0) {
        Text('设备状态没有变化')
          .fontSize(FontS.CAPTION)
          .fontColor(this.palette.textTertiary)
      } else {
        Flex({ wrap: FlexWrap.Wrap }) {
          ForEach(this.plan.changes, (item: DeviceChange) => {
            Text(changeText(item))
              .fontSize(FontS.MICRO)
              .fontColor(this.palette.primary)
              .padding({ left: Space.M, right: Space.M, top: Space.S, bottom: Space.S })
              .borderRadius(Radius.PILL)
              .backgroundColor(this.palette.primarySoft)
              .margin(Space.XS)
          }, (item: DeviceChange, index: number) => item.deviceId + '_ch_' + index.toString())
        }
        .width('100%')
      }
      if (this.plan.skipped.length > 0) {
        Column({ space: Space.XS }) {
          ForEach(this.plan.skipped, (text: string, index: number) => {
            Row({ space: Space.XS }) {
              Image($r('app.media.ic_warning'))
                .width(12)
                .height(12)
                .fillColor(this.palette.warning)
              Text(text)
                .fontSize(FontS.MICRO)
                .fontColor(this.palette.warning)
                .layoutWeight(1)
            }
            .width('100%')
            .alignItems(VerticalAlign.Center)
          }, (text: string, index: number) => 'skipped_' + index.toString())
        }
        .width('100%')
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .transition(TransitionEffect.OPACITY.combine(TransitionEffect.translate({ y: 10 })))
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      Text('')
        .width('100%')
        .height('100%')
        .backgroundColor(this.palette.shadow)
        .onClick(() => {
          this.onClose();
        })

      Column({ space: Space.M }) {
        Text('')
          .width(36)
          .height(4)
          .borderRadius(Radius.PILL)
          .backgroundColor(this.palette.track)

        Row({ space: Space.M }) {
          Column({ space: Space.XS }) {
            Text('联动执行 · 命中 ' + this.plan.matched.length.toString() + ' 条规则')
              .fontSize(FontS.H3)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.palette.textPrimary)
            Text(Fmt.timeFull(this.plan.startedAt) + ' · 耗时 ' + this.durationText())
              .fontSize(FontS.MICRO)
              .fontColor(this.palette.textTertiary)
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          Column() {
            Image($r('app.media.ic_close'))
              .width(18)
              .height(18)
              .fillColor(this.palette.textSecondary)
          }
          .width(40)
          .height(40)
          .borderRadius(Radius.PILL)
          .backgroundColor(this.palette.surfaceStrong)
          .justifyContent(FlexAlign.Center)
          .onClick(() => {
            this.onClose();
          })
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        Scroll() {
          Column({ space: Space.L }) {
            if (this.visibleSteps >= 1) {
              this.MatchedSection()
            }
            if (this.visibleSteps >= 2) {
              this.ActionsSection()
            }
            if (this.visibleSteps >= 3) {
              this.ConflictsSection()
            }
            if (this.visibleSteps >= 4) {
              this.ChangesSection()
            }
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .padding({ bottom: Space.M })
        }
        .layoutWeight(1)
        .width('100%')
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)

        Button('知道了', { type: ButtonType.Normal, stateEffect: true })
          .fontSize(FontS.BODY)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.palette.textInverse)
          .backgroundColor(this.palette.primary)
          .borderRadius(Radius.BUTTON)
          .height(48)
          .width('100%')
          .onClick(() => {
            this.onClose();
          })
      }
      .width('100%')
      .height('82%')
      .padding({ left: Space.PAGE, right: Space.PAGE, top: Space.M, bottom: Space.XXL })
      .borderRadius({ topLeft: Radius.HERO, topRight: Radius.HERO })
      .backgroundColor(this.palette.bgElevated)
      .border({ width: 1, color: this.palette.stroke })
      .shadow({ radius: 30, color: this.palette.shadow, offsetY: -6 })
      .transition(TransitionEffect.translate({ y: 300 }))
    }
    .width('100%')
    .height('100%')
    .transition(TransitionEffect.OPACITY)
  }
}

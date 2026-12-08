import { AppTheme, FontS, Motion, Palette, Radius, Space } from '../common/Theme';
import { Fmt } from '../common/Formatters';
import { ActionStep, Conflict, DeviceChange } from '../model/Rule';
import { TriggerLog } from '../model/Log';
import { AppStore } from '../viewmodel/AppStore';
import { EmptyState } from '../components/EmptyState';
import { StatusPill } from '../components/StatusPill';
import { ConfirmAction, ConfirmRequest } from '../components/ConfirmDialog';
import { actionStepText, changeText, conflictSummary, envSummary } from '../components/UiHelpers';

interface LogChip {
  key: string;
  label: string;
}

/**
 * 执行日志：时间线、全部/含冲突/手动筛选、点击展开详情（完整轨迹复述）、清空确认。
 * ForEach key 内包含展开状态，保证展开/收起能刷新（同键子节点不会重建）。
 */
@ComponentV2
export struct LogsView {
  @Require @Param store: AppStore;
  @Param palette: Palette = AppTheme.dark();
  @Event onAskConfirm: (request: ConfirmRequest) => void;
  @Local filterKey: string = 'ALL';
  @Local expandedId: string = '';
  @Local appearOpacity: number = 0;
  @Local appearOffset: number = 12;

  private chips: LogChip[] = [
    { key: 'ALL', label: '全部' },
    { key: 'CONFLICT', label: '含冲突' },
    { key: 'MANUAL', label: '手动' }
  ];

  aboutToAppear(): void {
    animateTo({ duration: Motion.NORMAL, curve: Curve.EaseOut }, () => {
      this.appearOpacity = 1;
      this.appearOffset = 0;
    });
  }

  private filteredLogs(): TriggerLog[] {
    const result: TriggerLog[] = [];
    for (let i = 0; i < this.store.logs.length; i++) {
      const log = this.store.logs[i];
      if (this.filterKey === 'CONFLICT' && log.conflicts.length === 0) {
        continue;
      }
      if (this.filterKey === 'MANUAL' && log.source !== 'MANUAL') {
        continue;
      }
      result.push(log);
    }
    return result;
  }

  private toggleExpand(id: string): void {
    animateTo({ duration: Motion.NORMAL, curve: Curve.EaseOut }, () => {
      this.expandedId = this.expandedId === id ? '' : id;
    });
  }

  private askClear(): void {
    this.onAskConfirm(new ConfirmRequest('清空执行日志',
      '将删除全部 ' + this.store.logs.length.toString() + ' 条执行日志，此操作不可恢复。规则与设备状态不受影响。',
      '清空日志', true, ConfirmAction.CLEAR_LOGS, ''));
  }

  private logTitle(log: TriggerLog): string {
    return log.scenarioName.length > 0 ? log.scenarioName : '手动联动';
  }

  @Builder
  DetailArea(log: TriggerLog) {
    Column({ space: Space.M }) {
      Text('')
        .width('100%')
        .height(1)
        .backgroundColor(this.palette.stroke)

      Row({ space: Space.XS }) {
        Image($r('app.media.ic_thermo'))
          .width(12)
          .height(12)
          .fillColor(this.palette.textTertiary)
        Text('环境快照：' + envSummary(log.env))
          .fontSize(FontS.MICRO)
          .fontColor(this.palette.textSecondary)
          .layoutWeight(1)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      if (log.matchedRuleNames.length > 0) {
        Column({ space: Space.XS }) {
          Text('命中规则')
            .fontSize(FontS.MICRO)
            .fontColor(this.palette.textTertiary)
          Flex({ wrap: FlexWrap.Wrap }) {
            ForEach(log.matchedRuleNames, (name: string, index: number) => {
              Text(name)
                .fontSize(FontS.MICRO)
                .fontColor(this.palette.primary)
                .padding({ left: Space.S, right: Space.S, top: Space.XS, bottom: Space.XS })
                .borderRadius(Radius.PILL)
                .backgroundColor(this.palette.primarySoft)
                .margin(Space.XS)
            }, (name: string, index: number) => 'm_' + index.toString())
          }
          .width('100%')
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
      }

      if (log.actions.length > 0) {
        Column({ space: Space.XS }) {
          Text('执行顺序')
            .fontSize(FontS.MICRO)
            .fontColor(this.palette.textTertiary)
          ForEach(log.actions, (step: ActionStep, index: number) => {
            Text(step.order.toString() + '. ' + step.ruleName + ' → ' + actionStepText(step) +
            (step.overridden ? '（' + step.note + '）' : ''))
              .fontSize(FontS.MICRO)
              .fontColor(step.overridden ? this.palette.warning : this.palette.textSecondary)
              .width('100%')
          }, (step: ActionStep, index: number) => 'a_' + index.toString())
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
      }

      if (log.changes.length > 0) {
        Column({ space: Space.XS }) {
          Text('设备变化')
            .fontSize(FontS.MICRO)
            .fontColor(this.palette.textTertiary)
          ForEach(log.changes, (change: DeviceChange, index: number) => {
            Text('· ' + changeText(change))
              .fontSize(FontS.MICRO)
              .fontColor(this.palette.textSecondary)
              .width('100%')
          }, (change: DeviceChange, index: number) => 'ch_' + index.toString())
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
      }

      if (log.conflicts.length > 0) {
        Column({ space: Space.XS }) {
          ForEach(log.conflicts, (conflict: Conflict, index: number) => {
            Column({ space: Space.XS }) {
              Row({ space: Space.XS }) {
                Image($r('app.media.ic_warning'))
                  .width(12)
                  .height(12)
                  .fillColor(this.palette.warning)
                Text(conflictSummary(conflict))
                  .fontSize(FontS.MICRO)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(this.palette.warning)
                  .layoutWeight(1)
              }
              .width('100%')
              .alignItems(VerticalAlign.Center)
              Text(conflict.reason)
                .fontSize(FontS.MICRO)
                .fontColor(this.palette.textTertiary)
            }
            .width('100%')
            .alignItems(HorizontalAlign.Start)
            .padding(Space.S)
            .borderRadius(Radius.CHIP)
            .backgroundColor(this.palette.warningSoft)
            .margin({ bottom: Space.XS })
          }, (conflict: Conflict, index: number) => 'cf_' + index.toString())
        }
        .width('100%')
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .transition(TransitionEffect.OPACITY)
  }

  @Builder
  LogItem(log: TriggerLog) {
    Column({ space: Space.M }) {
      Row({ space: Space.S }) {
        Text(Fmt.timeFull(log.ts))
          .fontSize(FontS.MICRO)
          .fontColor(this.palette.textTertiary)
        Text('·')
          .fontSize(FontS.MICRO)
          .fontColor(this.palette.textTertiary)
        Text(this.logTitle(log))
          .fontSize(FontS.BODY)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.palette.textPrimary)
          .layoutWeight(1)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        if (log.conflicts.length > 0) {
          StatusPill({
            palette: this.palette,
            text: '冲突 ' + log.conflicts.length.toString(),
            tone: 'warning'
          })
        }
        Image($r('app.media.ic_chevron'))
          .width(14)
          .height(14)
          .fillColor(this.palette.textTertiary)
          .rotate({ angle: this.expandedId === log.id ? 90 : 0 })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Row({ space: Space.S }) {
        Text('命中 ' + log.matchedRuleIds.length.toString() + ' 条')
          .fontSize(FontS.MICRO)
          .fontColor(this.palette.primary)
        Text('变化 ' + log.changes.length.toString() + ' 项')
          .fontSize(FontS.MICRO)
          .fontColor(this.palette.textSecondary)
        Text(log.source === 'MANUAL' ? '手动触发' : '场景触发')
          .fontSize(FontS.MICRO)
          .fontColor(this.palette.textTertiary)
          .layoutWeight(1)
        Text(this.expandedId === log.id ? '收起' : '展开')
          .fontSize(FontS.MICRO)
          .fontColor(this.palette.textTertiary)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      if (this.expandedId === log.id) {
        this.DetailArea(log)
      }
    }
    .width('100%')
    .padding(Space.L)
    .borderRadius(Radius.CARD)
    .backgroundColor(this.expandedId === log.id ? this.palette.surfaceStrong : this.palette.surface)
    .border({ width: 1, color: this.expandedId === log.id ? this.palette.strokeStrong : this.palette.stroke })
    .backdropBlur(20)
    .onClick(() => {
      this.toggleExpand(log.id);
    })
  }

  build() {
    Column({ space: Space.L }) {
      Row({ space: Space.M }) {
        Column({ space: Space.XS }) {
          Text('执行日志')
            .fontSize(FontS.H1)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.palette.textPrimary)
          Text('共 ' + this.store.logs.length.toString() + ' 条 · 只保留最近 200 条')
            .fontSize(FontS.MICRO)
            .fontColor(this.palette.textTertiary)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Column() {
          Image($r('app.media.ic_trash'))
            .width(18)
            .height(18)
            .fillColor(this.palette.danger)
        }
        .width(44)
        .height(44)
        .borderRadius(Radius.PILL)
        .backgroundColor(this.palette.dangerSoft)
        .border({ width: 1, color: this.palette.stroke })
        .justifyContent(FlexAlign.Center)
        .onClick(() => {
          this.askClear();
        })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Row({ space: Space.S }) {
        ForEach(this.chips, (chip: LogChip) => {
          Row({ space: Space.XS }) {
            if (chip.key === 'CONFLICT') {
              Image($r('app.media.ic_warning'))
                .width(12)
                .height(12)
                .fillColor(this.filterKey === chip.key ? this.palette.textInverse : this.palette.textTertiary)
            } else if (chip.key === 'MANUAL') {
              Image($r('app.media.ic_zap'))
                .width(12)
                .height(12)
                .fillColor(this.filterKey === chip.key ? this.palette.textInverse : this.palette.textTertiary)
            }
            Text(chip.label)
              .fontSize(FontS.CAPTION)
              .fontWeight(this.filterKey === chip.key ? FontWeight.Medium : FontWeight.Regular)
              .fontColor(this.filterKey === chip.key ? this.palette.textInverse : this.palette.textSecondary)
          }
          .padding({ left: Space.L, right: Space.L, top: Space.S, bottom: Space.S })
          .borderRadius(Radius.PILL)
          .backgroundColor(this.filterKey === chip.key ? this.palette.primary : this.palette.surface)
          .border({ width: 1, color: this.filterKey === chip.key ? this.palette.primary : this.palette.stroke })
          .onClick(() => {
            this.filterKey = chip.key;
          })
        }, (chip: LogChip) => 'log_' + chip.key + (this.filterKey === chip.key ? '_s' : '_n'))
      }
      .width('100%')

      if (this.store.logs.length === 0) {
        EmptyState({
          palette: this.palette,
          icon: $r('app.media.ic_nav_logs'),
          title: '还没有执行记录',
          description: '在控制台点击「立即联动」或载入一个场景，执行轨迹会自动归档到这里。',
          actionText: '',
          onAction: () => {
          }
        })
      } else if (this.filteredLogs().length === 0) {
        EmptyState({
          palette: this.palette,
          icon: $r('app.media.ic_filter'),
          title: '没有匹配的日志',
          description: '当前筛选条件下没有记录，试试切换为「全部」。',
          actionText: '查看全部',
          onAction: () => {
            this.filterKey = 'ALL';
          }
        })
      } else {
        List({ space: Space.M }) {
          ForEach(this.filteredLogs(), (log: TriggerLog) => {
            ListItem() {
              this.LogItem(log)
            }
          }, (log: TriggerLog) => log.id + (this.expandedId === log.id ? '_open' : '_close'))
          ListItem() {
            Text('')
              .width('100%')
              .height(Space.XXL)
          }
        }
        .layoutWeight(1)
        .width('100%')
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)
      }
    }
    .width('100%')
    .height('100%')
    .padding({ left: Space.PAGE, right: Space.PAGE, top: Space.L })
    .opacity(this.appearOpacity)
    .translate({ y: this.appearOffset })
    .transition(TransitionEffect.OPACITY.combine(TransitionEffect.translate({ y: 12 })))
  }
}

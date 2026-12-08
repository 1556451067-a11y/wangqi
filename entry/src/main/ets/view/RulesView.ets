import { AppTheme, FontS, Motion, Palette, Radius, Space } from '../common/Theme';
import { ExecutionPlan, Rule } from '../model/Rule';
import { AppStore } from '../viewmodel/AppStore';
import { RuleCard } from '../components/RuleCard';
import { EmptyState } from '../components/EmptyState';
import { ConfirmAction, ConfirmRequest } from '../components/ConfirmDialog';
import { ruleMatchesDevice, ruleActionSummary } from '../components/UiHelpers';

/** 筛选 Chip 定义 */
interface ChipDef {
  key: string;
  label: string;
}

/**
 * 规则中心：统计 + 启停/编辑/删除/新建 + 全部/已启用/已停用与设备双维筛选。
 * 删除走 Index 统一确认弹窗（全屏覆盖）。
 */
@ComponentV2
export struct RulesView {
  @Require @Param store: AppStore;
  @Param palette: Palette = AppTheme.dark();
  @Event onNew: () => void;
  @Event onEdit: (ruleId: string) => void;
  @Event onOpenTrace: (plan: ExecutionPlan) => void;
  @Event onAskConfirm: (request: ConfirmRequest) => void;
  @Local filterMode: string = 'ALL';
  @Local deviceFilter: string = '';
  @Local appearOpacity: number = 0;
  @Local appearOffset: number = 12;

  private modeChips: ChipDef[] = [
    { key: 'ALL', label: '全部' },
    { key: 'ENABLED', label: '已启用' },
    { key: 'DISABLED', label: '已停用' }
  ];

  aboutToAppear(): void {
    animateTo({ duration: Motion.NORMAL, curve: Curve.EaseOut }, () => {
      this.appearOpacity = 1;
      this.appearOffset = 0;
    });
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

  private deviceChips(): ChipDef[] {
    const result: ChipDef[] = [];
    result.push({ key: '', label: '全部设备' });
    for (let i = 0; i < this.store.devices.length; i++) {
      result.push({ key: this.store.devices[i].id, label: this.store.devices[i].name });
    }
    return result;
  }

  private filteredRules(): Rule[] {
    const result: Rule[] = [];
    for (let i = 0; i < this.store.rules.length; i++) {
      const rule = this.store.rules[i];
      if (this.filterMode === 'ENABLED' && !rule.enabled) {
        continue;
      }
      if (this.filterMode === 'DISABLED' && rule.enabled) {
        continue;
      }
      if (!ruleMatchesDevice(rule, this.deviceFilter)) {
        continue;
      }
      result.push(rule);
    }
    return result;
  }

  /** ForEach key 包含可变状态，保证规则更新后卡片重建刷新（同键不会更新子节点） */
  private ruleKey(rule: Rule): string {
    return rule.id + '_' + (rule.enabled ? '1' : '0') + '_' + rule.priority.toString() + '_' +
      rule.updatedAt.toString() + '_' + rule.triggerCount.toString() + '_' +
      rule.lastTriggeredAt.toString() + '_' + rule.name;
  }

  private async runAll(): Promise<void> {
    const plan: ExecutionPlan = await this.store.runLinkage();
    this.onOpenTrace(plan);
  }

  private toggleRule(rule: Rule, enabled: boolean): void {
    this.store.toggleRule(rule.id, enabled);
  }

  private askDelete(rule: Rule): void {
    this.onAskConfirm(new ConfirmRequest('删除规则', '确定删除「' + rule.name + '」？历史执行日志会保留。',
      '删除', true, ConfirmAction.DELETE_RULE, rule.id));
  }

  @Builder
  HeaderArea() {
    Column({ space: Space.L }) {
      Row({ space: Space.M }) {
        Column({ space: Space.XS }) {
          Text('规则中心')
            .fontSize(FontS.H1)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.palette.textPrimary)
          Text('共 ' + this.store.rules.length.toString() + ' 条 · 启用 ' +
          this.enabledCount().toString() + ' 条 · 优先级高者先执行')
            .fontSize(FontS.MICRO)
            .fontColor(this.palette.textTertiary)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Row({ space: Space.S }) {
          Column() {
            Image($r('app.media.ic_play'))
              .width(16)
              .height(16)
              .fillColor(this.palette.primary)
          }
          .width(44)
          .height(44)
          .borderRadius(Radius.PILL)
          .backgroundColor(this.palette.primarySoft)
          .border({ width: 1, color: this.palette.stroke })
          .justifyContent(FlexAlign.Center)
          .onClick(() => {
            this.runAll();
          })

          Button({ type: ButtonType.Normal, stateEffect: true }) {
            Row({ space: Space.XS }) {
              Image($r('app.media.ic_plus'))
                .width(16)
                .height(16)
                .fillColor(this.palette.textInverse)
              Text('新建规则')
                .fontSize(FontS.CAPTION)
                .fontWeight(FontWeight.Medium)
                .fontColor(this.palette.textInverse)
            }
            .alignItems(VerticalAlign.Center)
          }
          .height(44)
          .padding({ left: Space.L, right: Space.L })
          .borderRadius(Radius.BUTTON)
          .backgroundColor(this.palette.primary)
          .onClick(() => {
            this.onNew();
          })
        }
        .alignItems(VerticalAlign.Center)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Row({ space: Space.S }) {
        ForEach(this.modeChips, (chip: ChipDef) => {
          Text(chip.label)
            .fontSize(FontS.CAPTION)
            .fontWeight(this.filterMode === chip.key ? FontWeight.Medium : FontWeight.Regular)
            .fontColor(this.filterMode === chip.key ? this.palette.textInverse : this.palette.textSecondary)
            .padding({ left: Space.L, right: Space.L, top: Space.S, bottom: Space.S })
            .borderRadius(Radius.PILL)
            .backgroundColor(this.filterMode === chip.key ? this.palette.primary : this.palette.surface)
            .border({ width: 1, color: this.filterMode === chip.key ? this.palette.primary : this.palette.stroke })
            .onClick(() => {
              this.filterMode = chip.key;
            })
        }, (chip: ChipDef) => chip.key + (this.filterMode === chip.key ? '_s' : '_n'))
      }
      .width('100%')

      Scroll() {
        Row({ space: Space.S }) {
          ForEach(this.deviceChips(), (chip: ChipDef) => {
            Text(chip.label)
              .fontSize(FontS.CAPTION)
              .fontColor(this.deviceFilter === chip.key ? this.palette.primary : this.palette.textTertiary)
              .padding({ left: Space.M, right: Space.M, top: Space.S, bottom: Space.S })
              .borderRadius(Radius.PILL)
              .backgroundColor(this.deviceFilter === chip.key ? this.palette.primarySoft : this.palette.surface)
              .border({
                width: 1,
                color: this.deviceFilter === chip.key ? this.palette.primary : this.palette.stroke
              })
              .onClick(() => {
                this.deviceFilter = chip.key;
              })
          }, (chip: ChipDef) => 'dev_' + chip.key + (this.deviceFilter === chip.key ? '_s' : '_n'))
        }
        .padding({ right: Space.PAGE })
      }
      .width('100%')
      .height(36)
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    Column({ space: Space.L }) {
      this.HeaderArea()

      if (this.store.rules.length === 0) {
        EmptyState({
          palette: this.palette,
          icon: $r('app.media.ic_nav_rules'),
          title: '还没有自动化规则',
          description: '把「环境条件」和「设备动作」组合起来，让宿舍自己照顾自己。',
          actionText: '创建第一条规则',
          onAction: () => {
            this.onNew();
          }
        })
      } else if (this.filteredRules().length === 0) {
        EmptyState({
          palette: this.palette,
          icon: $r('app.media.ic_filter'),
          title: '没有匹配的规则',
          description: '换一个筛选条件试试，或清除筛选查看全部规则。',
          actionText: '清除筛选',
          onAction: () => {
            this.filterMode = 'ALL';
            this.deviceFilter = '';
          }
        })
      } else {
        Scroll() {
          Column({ space: Space.M }) {
            ForEach(this.filteredRules(), (rule: Rule) => {
              RuleCard({
                palette: this.palette,
                rule: rule,
                actionSummary: ruleActionSummary(rule, this.store.devices),
                onToggle: (enabled: boolean) => {
                  this.toggleRule(rule, enabled);
                },
                onEdit: () => {
                  this.onEdit(rule.id);
                },
                onDelete: () => {
                  this.askDelete(rule);
                }
              })
            }, (rule: Rule) => this.ruleKey(rule))
            Text('')
              .width('100%')
              .height(Space.XXL)
          }
          .width('100%')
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

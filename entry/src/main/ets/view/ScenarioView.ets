import { AppTheme, FontS, Motion, Palette, Radius, Space } from '../common/Theme';
import { Fmt } from '../common/Formatters';
import { ExecutionPlan, Rule } from '../model/Rule';
import { Scenario } from '../model/Scenario';
import { TriggerLog } from '../model/Log';
import { AppStore } from '../viewmodel/AppStore';
import { RuleEngine } from '../core/RuleEngine';
import { GlassCard } from '../components/GlassCard';
import { SectionHeader } from '../components/SectionHeader';
import { StatusPill } from '../components/StatusPill';
import { iconByName } from '../components/Icons';
import { envCompact, envSummary, planFromLog } from '../components/UiHelpers';

/**
 * 场景演练：4 组预设 + 自定义场景。
 * 每张卡进入页面时用 RuleEngine.isMatched 预计算命中规则（只读，不写日志）；
 * 「载入并执行」= 载入环境 → 立即联动 → 打开轨迹弹层（Index 统一渲染）。
 */
@ComponentV2
export struct ScenarioView {
  @Require @Param store: AppStore;
  @Param palette: Palette = AppTheme.dark();
  @Event onOpenTrace: (plan: ExecutionPlan) => void;
  @Local runningScenarioId: string = '';
  @Local showSave: boolean = false;
  @Local nameInput: string = '';
  @Local appearOpacity: number = 0;
  @Local appearOffset: number = 12;

  aboutToAppear(): void {
    animateTo({ duration: Motion.NORMAL, curve: Curve.EaseOut }, () => {
      this.appearOpacity = 1;
      this.appearOffset = 0;
    });
  }

  /** 预计算某场景会命中哪些启用规则（与引擎同一判定实现） */
  private matchedRules(scenario: Scenario): Rule[] {
    const result: Rule[] = [];
    for (let i = 0; i < this.store.rules.length; i++) {
      const rule = this.store.rules[i];
      if (rule.enabled && RuleEngine.isMatched(rule, scenario.env)) {
        result.push(rule);
      }
    }
    return result;
  }

  private matchedNames(scenario: Scenario): string {
    const matched = this.matchedRules(scenario);
    if (matched.length === 0) {
      return '当前无规则命中';
    }
    let text = '命中 ' + matched.length.toString() + ' 条：';
    for (let i = 0; i < matched.length; i++) {
      if (i > 0) {
        text += '、';
      }
      text += matched[i].name;
    }
    return text;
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

  private customScenarios(): Scenario[] {
    const result: Scenario[] = [];
    for (let i = 0; i < this.store.scenarios.length; i++) {
      if (!this.store.scenarios[i].isPreset) {
        result.push(this.store.scenarios[i]);
      }
    }
    return result;
  }

  private recentLogs(): TriggerLog[] {
    const result: TriggerLog[] = [];
    for (let i = 0; i < this.store.logs.length && result.length < 5; i++) {
      if (this.store.logs[i].source.startsWith('SCENARIO')) {
        result.push(this.store.logs[i]);
      }
    }
    return result;
  }

  /** 规则状态指纹：规则启停/编辑后场景卡需重建，避免 ForEach 同键不刷新 */
  private rulesKey(): string {
    let key = this.store.rules.length.toString();
    for (let i = 0; i < this.store.rules.length; i++) {
      const rule = this.store.rules[i];
      key += '_' + (rule.enabled ? '1' : '0') + '_' + rule.priority.toString() + '_' +
        rule.updatedAt.toString();
    }
    return key;
  }
  private async loadAndRun(scenario: Scenario): Promise<void> {
    this.runningScenarioId = scenario.id;
    await this.store.loadScenario(scenario);
    const plan: ExecutionPlan = await this.store.runLinkage(scenario);
    this.runningScenarioId = '';
    this.onOpenTrace(plan);
  }

  private openSaveDialog(): void {
    this.nameInput = '';
    animateTo({ duration: Motion.NORMAL, curve: Curve.EaseOut }, () => {
      this.showSave = true;
    });
  }

  private closeSaveDialog(): void {
    animateTo({ duration: Motion.FAST, curve: Curve.EaseOut }, () => {
      this.showSave = false;
    });
  }

  private async confirmSave(): Promise<void> {
    const name = this.nameInput.trim();
    if (name.length === 0) {
      this.store.showToast('请先输入场景名称');
      return;
    }
    const ok: boolean = await this.store.saveCurrentAsScenario(name);
    this.closeSaveDialog();
    if (ok) {
      this.store.showToast('已保存场景：' + name);
    } else {
      this.store.showToast('保存失败：名称重复或已达 8 个上限');
    }
  }

  @Builder
  ScenarioCard(scenario: Scenario) {
    GlassCard({
      palette: this.palette,
      contentPadding: Space.L,
      radius: Radius.CARD,
      tinted: this.store.activeScenarioId === scenario.id,
      active: this.store.activeScenarioId === scenario.id,
      onTap: () => {
      }
    }) {
      Column({ space: Space.M }) {
        Row({ space: Space.S }) {
          Column() {
            Image(iconByName(scenario.icon))
              .width(22)
              .height(22)
              .fillColor(this.palette.primary)
          }
          .width(40)
          .height(40)
          .borderRadius(Radius.CHIP)
          .backgroundColor(this.palette.primarySoft)
          .justifyContent(FlexAlign.Center)

          Column({ space: Space.XS }) {
            Text(scenario.name)
              .fontSize(FontS.H3)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.palette.textPrimary)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
            Text(envCompact(scenario.env))
              .fontSize(FontS.MICRO)
              .fontColor(this.palette.textTertiary)
              .maxLines(2)
              .lineHeight(16)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        Text(this.matchedNames(scenario))
          .fontSize(FontS.MICRO)
          .fontColor(this.matchedRules(scenario).length > 0 ? this.palette.primary : this.palette.textTertiary)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .lineHeight(16)

        Button({ type: ButtonType.Normal, stateEffect: true }) {
          Row({ space: Space.XS }) {
            if (this.runningScenarioId === scenario.id) {
              LoadingProgress()
                .width(14)
                .height(14)
                .color(this.palette.textInverse)
            } else {
              Image($r('app.media.ic_play'))
                .width(14)
                .height(14)
                .fillColor(this.palette.textInverse)
            }
            Text('载入并执行')
              .fontSize(FontS.MICRO)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.palette.textInverse)
          }
          .alignItems(VerticalAlign.Center)
        }
        .width('100%')
        .height(40)
        .borderRadius(Radius.CHIP)
        .backgroundColor(this.palette.primary)
        .enabled(this.runningScenarioId !== scenario.id)
        .onClick(() => {
          this.loadAndRun(scenario);
        })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
  }

  @Builder
  RecentSection() {
    Column({ space: Space.M }) {
      SectionHeader({
        palette: this.palette,
        title: '演练记录',
        subtitle: '最近 5 次场景执行，点击查看执行轨迹',
        actionText: '',
        onAction: () => {
        }
      })
      if (this.recentLogs().length === 0) {
        Text('还没有场景演练记录，载入一个场景试试。')
          .fontSize(FontS.CAPTION)
          .fontColor(this.palette.textTertiary)
      } else {
        Column() {
          ForEach(this.recentLogs(), (log: TriggerLog, index: number) => {
            Column() {
              Row({ space: Space.M }) {
                Column() {
                  Image($r('app.media.ic_chevron'))
                    .width(14)
                    .height(14)
                    .fillColor(this.palette.textTertiary)
                }
                .width(28)
                .height(28)
                .borderRadius(Radius.PILL)
                .backgroundColor(this.palette.surfaceStrong)
                .justifyContent(FlexAlign.Center)

                Column({ space: Space.XS }) {
                  Row({ space: Space.S }) {
                    Text(log.scenarioName.length > 0 ? log.scenarioName : '手动联动')
                      .fontSize(FontS.BODY)
                      .fontWeight(FontWeight.Medium)
                      .fontColor(this.palette.textPrimary)
                      .maxLines(1)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })
                    if (log.conflicts.length > 0) {
                      StatusPill({
                        palette: this.palette,
                        text: '冲突 ' + log.conflicts.length.toString(),
                        tone: 'warning'
                      })
                    }
                  }
                  .alignItems(VerticalAlign.Center)
                  Text('命中 ' + log.matchedRuleIds.length.toString() + ' 条 · 变化 ' +
                  log.changes.length.toString() + ' 项 · ' + Fmt.timeFull(log.ts))
                    .fontSize(FontS.MICRO)
                    .fontColor(this.palette.textTertiary)
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)

                Image($r('app.media.ic_chevron'))
                  .width(14)
                  .height(14)
                  .fillColor(this.palette.textTertiary)
              }
              .width('100%')
              .padding({ top: Space.M, bottom: Space.M })
              .alignItems(VerticalAlign.Center)
              .onClick(() => {
                this.onOpenTrace(planFromLog(log));
              })
              if (index < this.recentLogs().length - 1) {
                Text('')
                  .width('100%')
                  .height(1)
                  .backgroundColor(this.palette.stroke)
              }
            }
            .width('100%')
          }, (log: TriggerLog) => log.id)
        }
        .width('100%')
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  SaveDialog() {
    Stack({ alignContent: Alignment.Center }) {
      Text('')
        .width('100%')
        .height('100%')
        .backgroundColor(this.palette.shadow)
        .onClick(() => {
          this.closeSaveDialog();
        })

      Column({ space: Space.XL }) {
        Column({ space: Space.S }) {
          Text('保存为场景')
            .fontSize(FontS.H3)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.palette.textPrimary)
          Text('保存当前模拟环境：' + envSummary(this.store.env))
            .fontSize(FontS.MICRO)
            .fontColor(this.palette.textTertiary)
            .maxLines(2)
        }
        .alignItems(HorizontalAlign.Start)
        .width('100%')

        TextInput({ text: this.nameInput, placeholder: '场景名称（如：考试周专注模式）' })
          .fontSize(FontS.BODY)
          .fontColor(this.palette.textPrimary)
          .placeholderColor(this.palette.textTertiary)
          .placeholderFont({ size: FontS.CAPTION })
          .height(48)
          .borderRadius(Radius.INPUT)
          .backgroundColor(this.palette.surfaceStrong)
          .padding({ left: Space.L, right: Space.L })
          .maxLength(12)
          .onChange((value: string) => {
            this.nameInput = value;
          })

        Row({ space: Space.M }) {
          Button('取消', { type: ButtonType.Normal, stateEffect: true })
            .fontSize(FontS.BODY)
            .fontColor(this.palette.textPrimary)
            .backgroundColor(this.palette.surfaceStrong)
            .borderRadius(Radius.BUTTON)
            .height(44)
            .layoutWeight(1)
            .onClick(() => {
              this.closeSaveDialog();
            })
          Button('保存', { type: ButtonType.Normal, stateEffect: true })
            .fontSize(FontS.BODY)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.palette.textInverse)
            .backgroundColor(this.palette.primary)
            .borderRadius(Radius.BUTTON)
            .height(44)
            .layoutWeight(1)
            .onClick(() => {
              this.confirmSave();
            })
        }
        .width('100%')
      }
      .width('84%')
      .padding(Space.XXL)
      .borderRadius(Radius.HERO)
      .backgroundColor(this.palette.bgElevated)
      .border({ width: 1, color: this.palette.strokeStrong })
      .shadow({ radius: 30, color: this.palette.shadow, offsetY: Space.M })
    }
    .width('100%')
    .height('100%')
    .transition(TransitionEffect.OPACITY)
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      Column({ space: Space.L }) {
        Row({ space: Space.M }) {
          Column({ space: Space.S }) {
            Text('场景演练')
              .fontSize(FontS.H1)
              .lineHeight(32)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.palette.textPrimary)
            Text('载入一组模拟环境，一键观察规则联动结果')
              .fontSize(FontS.CAPTION)
              .fontColor(this.palette.textTertiary)
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          Button({ type: ButtonType.Normal, stateEffect: true }) {
            Row({ space: Space.XS }) {
              Image($r('app.media.ic_plus'))
                .width(14)
                .height(14)
                .fillColor(this.palette.primary)
              Text('保存当前环境')
                .fontSize(FontS.MICRO)
                .fontWeight(FontWeight.Medium)
                .fontColor(this.palette.primary)
            }
            .alignItems(VerticalAlign.Center)
          }
          .height(40)
          .padding({ left: Space.M, right: Space.M })
          .borderRadius(Radius.BUTTON)
          .backgroundColor(this.palette.surfaceStrong)
          .border({ width: 1, color: this.palette.primary })
          .onClick(() => {
            this.openSaveDialog();
          })
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        Scroll() {
          Column({ space: Space.L }) {
            Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
              ForEach(this.presetScenarios(), (scenario: Scenario) => {
                Column() {
                  this.ScenarioCard(scenario)
                }
                .width('48.5%')
                .margin({ bottom: Space.CARD_GAP })
              }, (scenario: Scenario) => scenario.id +
                (this.store.activeScenarioId === scenario.id ? '_a' : '_n') + this.rulesKey())
            }
            .width('100%')

            if (this.customScenarios().length > 0) {
              Column({ space: Space.M }) {
                SectionHeader({
                  palette: this.palette,
                  title: '自定义场景',
                  subtitle: '由当前环境保存而来，最多 8 个',
                  actionText: '',
                  onAction: () => {
                  }
                })
                Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
                  ForEach(this.customScenarios(), (scenario: Scenario) => {
                    Column() {
                      this.ScenarioCard(scenario)
                    }
                    .width('48.5%')
                    .margin({ bottom: Space.CARD_GAP })
                  }, (scenario: Scenario) => 'custom_' + scenario.id +
                    (this.store.activeScenarioId === scenario.id ? '_a' : '_n') + this.rulesKey())
                }
                .width('100%')
              }
              .width('100%')
              .alignItems(HorizontalAlign.Start)
            }

            this.RecentSection()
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
      .width('100%')
      .height('100%')
      .padding({ left: Space.PAGE, right: Space.PAGE, top: Space.L })
      .opacity(this.appearOpacity)
      .translate({ y: this.appearOffset })

      if (this.showSave) {
        this.SaveDialog()
      }
    }
    .width('100%')
    .height('100%')
    .transition(TransitionEffect.OPACITY.combine(TransitionEffect.translate({ y: 12 })))
  }
}

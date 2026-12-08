import { AppTheme, FontS, Palette, Radius, Space } from '../common/Theme';
import { Fmt } from '../common/Formatters';
import { AcMode, DeviceProperty, DeviceState, propertiesOf } from '../model/Device';
import { EnvSpec, MetricType } from '../model/Env';
import { Comparator, CompareOp, MatchMode, Rule, RuleAction, ValidationResult, opSymbol } from '../model/Rule';
import { AppStore } from '../viewmodel/AppStore';
import { GlassCard } from '../components/GlassCard';
import { SectionHeader } from '../components/SectionHeader';
import { Segmented } from '../components/Segmented';
import { ValueStepper } from '../components/Stepper';
import { defaultValueOf, ruleActionSummary } from '../components/UiHelpers';

/**
 * 单条触发条件行（独立组件，便于用 @Param 增量刷新——
 * 若用 ForEach(index) 渲染，数据整体替换后同键子节点不会刷新，滑杆会显示旧值）。
 */
@ComponentV2
struct ConditionRow {
  @Param palette: Palette = AppTheme.dark();
  @Param cond: Comparator = new Comparator();
  @Param rowIndex: number = 0;
  @Param conditionCount: number = 1;
  @Event onMetric: (rowIndex: number, optionIndex: number) => void;
  @Event onOp: (rowIndex: number, optionIndex: number) => void;
  @Event onValue: (rowIndex: number, value: number) => void;
  @Event onDelete: (rowIndex: number) => void;

  private metricList(): MetricType[] {
    return [MetricType.TEMPERATURE, MetricType.HUMIDITY, MetricType.LUX, MetricType.PM25];
  }

  private metricIndex(): number {
    const list = this.metricList();
    for (let i = 0; i < list.length; i++) {
      if (list[i] === this.cond.metric) {
        return i;
      }
    }
    return 0;
  }

  private opList(): CompareOp[] {
    return [CompareOp.GTE, CompareOp.GT, CompareOp.LTE, CompareOp.LT, CompareOp.EQ];
  }

  private opIndex(): number {
    const list = this.opList();
    for (let i = 0; i < list.length; i++) {
      if (list[i] === this.cond.op) {
        return i;
      }
    }
    return 0;
  }

  private metricOptions(): SelectOption[] {
    const list: SelectOption[] = [];
    const metrics = this.metricList();
    for (let i = 0; i < metrics.length; i++) {
      list.push({ value: EnvSpec.label(metrics[i]) });
    }
    return list;
  }

  private opOptions(): SelectOption[] {
    const list: SelectOption[] = [];
    const ops = this.opList();
    for (let i = 0; i < ops.length; i++) {
      list.push({ value: opSymbol(ops[i]) });
    }
    return list;
  }

  build() {
    Column({ space: Space.M }) {
      Row({ space: Space.S }) {
        Select(this.metricOptions())
          .selected(this.metricIndex())
          .value(EnvSpec.label(this.cond.metric))
          .font({ size: FontS.CAPTION, weight: FontWeight.Medium })
          .fontColor(this.palette.textPrimary)
          .selectedOptionFont({ size: FontS.CAPTION })
          .selectedOptionFontColor(this.palette.primary)
          .optionFont({ size: FontS.CAPTION })
          .optionFontColor(this.palette.textSecondary)
          .backgroundColor(this.palette.surfaceStrong)
          .borderRadius(Radius.CHIP)
          .onSelect((optionIndex: number, value: string) => {
            this.onMetric(this.rowIndex, optionIndex);
          })

        Select(this.opOptions())
          .selected(this.opIndex())
          .value(opSymbol(this.cond.op))
          .font({ size: FontS.CAPTION, weight: FontWeight.Medium })
          .fontColor(this.palette.primary)
          .selectedOptionFont({ size: FontS.CAPTION })
          .selectedOptionFontColor(this.palette.primary)
          .optionFont({ size: FontS.CAPTION })
          .optionFontColor(this.palette.textSecondary)
          .backgroundColor(this.palette.surfaceStrong)
          .borderRadius(Radius.CHIP)
          .onSelect((optionIndex: number, value: string) => {
            this.onOp(this.rowIndex, optionIndex);
          })

        Column() {
          Image($r('app.media.ic_trash'))
            .width(15)
            .height(15)
            .fillColor(this.conditionCount > 1 ? this.palette.danger : this.palette.textTertiary)
        }
        .width(40)
        .height(40)
        .borderRadius(Radius.CHIP)
        .backgroundColor(this.palette.surfaceStrong)
        .justifyContent(FlexAlign.Center)
        .onClick(() => {
          this.onDelete(this.rowIndex);
        })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Row({ space: Space.S }) {
        Text('阈值')
          .fontSize(FontS.MICRO)
          .fontColor(this.palette.textTertiary)
        Slider({
          value: this.cond.value,
          min: EnvSpec.min(this.cond.metric),
          max: EnvSpec.max(this.cond.metric),
          step: EnvSpec.step(this.cond.metric),
          style: SliderStyle.OutSet
        })
          .layoutWeight(1)
          .trackThickness(6)
          .blockColor(this.palette.textPrimary)
          .selectedColor(this.palette.primary)
          .trackColor(this.palette.track)
          .onChange((value: number, mode: SliderChangeMode) => {
            this.onValue(this.rowIndex, value);
          })
        Text(EnvSpec.format(this.cond.metric, this.cond.value))
          .fontSize(FontS.CAPTION)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.palette.primary)
          .width(72)
          .textAlign(TextAlign.End)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .padding(Space.M)
    .borderRadius(Radius.INPUT)
    .backgroundColor(this.palette.surfaceStrong)
    .border({ width: 1, color: this.palette.stroke })
  }
}

/** 单条执行动作行：设备下拉 → 属性下拉（随设备类型变化）→ 值控件 */
@ComponentV2
struct ActionRow {
  @Param palette: Palette = AppTheme.dark();
  @Param action: RuleAction = new RuleAction();
  @Param rowIndex: number = 0;
  @Param actionCount: number = 1;
  @Param devices: DeviceState[] = [];
  @Event onDevice: (rowIndex: number, optionIndex: number) => void;
  @Event onProperty: (rowIndex: number, optionIndex: number) => void;
  @Event onValue: (rowIndex: number, valueText: string) => void;
  @Event onDelete: (rowIndex: number) => void;

  private deviceOf(deviceId: string): DeviceState {
    for (let i = 0; i < this.devices.length; i++) {
      if (this.devices[i].id === deviceId) {
        return this.devices[i];
      }
    }
    return new DeviceState();
  }

  private deviceIndex(): number {
    for (let i = 0; i < this.devices.length; i++) {
      if (this.devices[i].id === this.action.deviceId) {
        return i;
      }
    }
    return 0;
  }

  private deviceOptions(): SelectOption[] {
    const list: SelectOption[] = [];
    for (let i = 0; i < this.devices.length; i++) {
      list.push({ value: this.devices[i].name });
    }
    return list;
  }

  private propertyOptions(): SelectOption[] {
    const list: SelectOption[] = [];
    const props = propertiesOf(this.deviceOf(this.action.deviceId).type);
    for (let i = 0; i < props.length; i++) {
      list.push({ value: Fmt.propertyLabel(props[i]) });
    }
    return list;
  }

  private propertyIndex(): number {
    const props = propertiesOf(this.deviceOf(this.action.deviceId).type);
    for (let i = 0; i < props.length; i++) {
      if (props[i] === this.action.property) {
        return i;
      }
    }
    return 0;
  }

  private actionNumber(): number {
    const raw = Number(this.action.value);
    const min = Fmt.propertyMin(this.action.property);
    const max = Fmt.propertyMax(this.action.property);
    if (isNaN(raw)) {
      return min;
    }
    if (raw < min) {
      return min;
    }
    if (raw > max) {
      return max;
    }
    return raw;
  }

  private acModeList(): AcMode[] {
    return [AcMode.COOL, AcMode.DRY, AcMode.FAN, AcMode.AUTO];
  }

  private acModeIndex(): number {
    const list = this.acModeList();
    for (let i = 0; i < list.length; i++) {
      if (list[i] === this.action.value) {
        return i;
      }
    }
    return 0;
  }

  private acModeValueAt(index: number): string {
    const list = this.acModeList();
    if (index >= 0 && index < list.length) {
      return list[index];
    }
    return AcMode.COOL;
  }

  build() {
    Column({ space: Space.M }) {
      Row({ space: Space.S }) {
        Select(this.deviceOptions())
          .selected(this.deviceIndex())
          .value(this.deviceOf(this.action.deviceId).name)
          .font({ size: FontS.CAPTION, weight: FontWeight.Medium })
          .fontColor(this.palette.textPrimary)
          .selectedOptionFont({ size: FontS.CAPTION })
          .selectedOptionFontColor(this.palette.primary)
          .optionFont({ size: FontS.CAPTION })
          .optionFontColor(this.palette.textSecondary)
          .backgroundColor(this.palette.surfaceStrong)
          .borderRadius(Radius.CHIP)
          .onSelect((optionIndex: number, value: string) => {
            this.onDevice(this.rowIndex, optionIndex);
          })

        Select(this.propertyOptions())
          .selected(this.propertyIndex())
          .value(Fmt.propertyLabel(this.action.property))
          .font({ size: FontS.CAPTION, weight: FontWeight.Medium })
          .fontColor(this.palette.secondary)
          .selectedOptionFont({ size: FontS.CAPTION })
          .selectedOptionFontColor(this.palette.secondary)
          .optionFont({ size: FontS.CAPTION })
          .optionFontColor(this.palette.textSecondary)
          .backgroundColor(this.palette.surfaceStrong)
          .borderRadius(Radius.CHIP)
          .onSelect((optionIndex: number, value: string) => {
            this.onProperty(this.rowIndex, optionIndex);
          })

        Column() {
          Image($r('app.media.ic_trash'))
            .width(15)
            .height(15)
            .fillColor(this.actionCount > 1 ? this.palette.danger : this.palette.textTertiary)
        }
        .width(40)
        .height(40)
        .borderRadius(Radius.CHIP)
        .backgroundColor(this.palette.surfaceStrong)
        .justifyContent(FlexAlign.Center)
        .onClick(() => {
          this.onDelete(this.rowIndex);
        })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      if (Fmt.propertyKind(this.action.property) === 'BOOL') {
        Row({ space: Space.M }) {
          Column({ space: Space.XS }) {
            Text('目标状态')
              .fontSize(FontS.MICRO)
              .fontColor(this.palette.textTertiary)
            Text(this.action.value === 'true' ? '开启' : '关闭')
              .fontSize(FontS.CAPTION)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.action.value === 'true' ? this.palette.primary : this.palette.textSecondary)
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          Toggle({ type: ToggleType.Switch, isOn: this.action.value === 'true' })
            .selectedColor(this.palette.primary)
            .switchPointColor(this.palette.textInverse)
            .onChange((isOn: boolean) => {
              this.onValue(this.rowIndex, isOn ? 'true' : 'false');
            })
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
      } else if (Fmt.propertyKind(this.action.property) === 'MODE') {
        Column({ space: Space.S }) {
          Text('运行模式')
            .fontSize(FontS.MICRO)
            .fontColor(this.palette.textTertiary)
            .width('100%')
          Segmented({
            palette: this.palette,
            options: ['制冷', '除湿', '送风', '自动'],
            selectedIndex: this.acModeIndex(),
            onSelect: (index: number) => {
              this.onValue(this.rowIndex, this.acModeValueAt(index));
            }
          })
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
      } else if (Fmt.propertyKind(this.action.property) === 'LEVEL') {
        Row({ space: Space.M }) {
          Column({ space: Space.XS }) {
            Text('目标档位')
              .fontSize(FontS.MICRO)
              .fontColor(this.palette.textTertiary)
            Text(Math.round(this.actionNumber()).toString() + ' 档')
              .fontSize(FontS.CAPTION)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.palette.primary)
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          ValueStepper({
            palette: this.palette,
            value: this.actionNumber(),
            min: 1,
            max: 3,
            step: 1,
            unit: ' 档',
            onChanged: (value: number) => {
              this.onValue(this.rowIndex, Math.round(value).toString());
            }
          })
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
      } else {
        Row({ space: Space.S }) {
          Text(Fmt.propertyLabel(this.action.property))
            .fontSize(FontS.MICRO)
            .fontColor(this.palette.textTertiary)
          Slider({
            value: this.actionNumber(),
            min: Fmt.propertyMin(this.action.property),
            max: Fmt.propertyMax(this.action.property),
            step: Fmt.propertyStep(this.action.property),
            style: SliderStyle.OutSet
          })
            .layoutWeight(1)
            .trackThickness(6)
            .blockColor(this.palette.textPrimary)
            .selectedColor(this.palette.primary)
            .trackColor(this.palette.track)
            .onChange((value: number, mode: SliderChangeMode) => {
              this.onValue(this.rowIndex, Fmt.clampProperty(this.action.property, value).toString());
            })
          Text(Fmt.propertyValueText(this.action.property, this.action.value))
            .fontSize(FontS.CAPTION)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.palette.primary)
            .width(72)
            .textAlign(TextAlign.End)
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
      }
    }
    .width('100%')
    .padding(Space.M)
    .borderRadius(Radius.INPUT)
    .backgroundColor(this.palette.surfaceStrong)
    .border({ width: 1, color: this.palette.stroke })
  }
}

/**
 * 规则编辑器（NavDestination，路由名 ruleEditor）：
 * 基础信息 / 触发条件（1–3，ALL|ANY）/ 执行动作（1–3）/ 冲突预检 / 校验红字。
 * 条件与动作行用独立子组件 + 固定 3 槽位渲染，保证 @Param 增量刷新（滑杆实时值不错乱）。
 */
@ComponentV2
export struct RuleEditorPage {
  @Require @Param store: AppStore;
  @Require @Param pathStack: NavPathStack;
  @Param ruleId: string = '';
  @Local theme: Palette = AppTheme.dark();
  @Local isNew: boolean = true;
  @Local editingId: string = '';
  @Local name: string = '';
  @Local priority: number = 5;
  @Local ruleEnabled: boolean = true;
  @Local matchMode: MatchMode = MatchMode.ALL;
  @Local conditions: Comparator[] = [];
  @Local actions: RuleAction[] = [];
  @Local warnings: string[] = [];
  @Local errors: string[] = [];
  @Local createdAt: number = 0;
  @Local lastTriggeredAt: number = 0;
  @Local triggerCount: number = 0;
  @Local saving: boolean = false;
  @Local shakeX: number = 0;

  aboutToAppear(): void {
    this.theme = AppTheme.of(this.store.themeMode);
    this.loadDraft();
  }

  @Monitor('store.themeMode')
  onThemeModeChanged(): void {
    this.theme = AppTheme.of(this.store.themeMode);
  }

  // ===================== 数据装载与基础方法 =====================

  private loadDraft(): void {
    let draft: Rule = this.store.createDraftRule();
    this.isNew = true;
    if (this.ruleId.length > 0) {
      const existing: Rule | null = this.store.getRule(this.ruleId);
      if (existing !== null) {
        draft = existing;
        this.isNew = false;
      }
    }
    this.editingId = draft.id;
    this.name = draft.name;
    this.priority = draft.priority;
    this.ruleEnabled = draft.enabled;
    this.matchMode = draft.matchMode;
    this.conditions = this.cloneConditions(draft.conditions);
    this.actions = this.cloneActions(draft.actions);
    this.createdAt = draft.createdAt;
    this.lastTriggeredAt = draft.lastTriggeredAt;
    this.triggerCount = draft.triggerCount;
    // 兜底：条件/动作至少各 1 条（校验会阻止保存空表单，但 UI 槽位需要安全索引）
    if (this.conditions.length === 0) {
      this.conditions = [new Comparator(MetricType.TEMPERATURE, CompareOp.GTE, 28)];
    }
    if (this.actions.length === 0) {
      const device = this.store.devices.length > 0 ? this.store.devices[0] : new DeviceState();
      const props = propertiesOf(device.type);
      const property = props.length > 0 ? props[0] : DeviceProperty.POWER;
      this.actions = [new RuleAction(device.id, property, defaultValueOf(property))];
    }
    this.refreshWarnings();
  }

  private cloneConditions(list: Comparator[]): Comparator[] {
    const result: Comparator[] = [];
    for (let i = 0; i < list.length; i++) {
      result.push(list[i].clone());
    }
    return result;
  }

  private cloneActions(list: RuleAction[]): RuleAction[] {
    const result: RuleAction[] = [];
    for (let i = 0; i < list.length; i++) {
      result.push(list[i].clone());
    }
    return result;
  }

  private draftRule(): Rule {
    return new Rule(this.editingId, this.name, this.ruleEnabled, this.priority, this.matchMode,
      this.cloneConditions(this.conditions), this.cloneActions(this.actions),
      this.createdAt, Date.now(), this.lastTriggeredAt, this.triggerCount);
  }

  private refreshWarnings(): void {
    this.warnings = this.store.precheckRule(this.draftRule());
    if (this.errors.length > 0) {
      this.errors = [];
    }
  }

  private metricAt(index: number): MetricType {
    const list: MetricType[] = [MetricType.TEMPERATURE, MetricType.HUMIDITY, MetricType.LUX, MetricType.PM25];
    if (index >= 0 && index < list.length) {
      return list[index];
    }
    return MetricType.TEMPERATURE;
  }

  private opAt(index: number): CompareOp {
    const list: CompareOp[] = [CompareOp.GTE, CompareOp.GT, CompareOp.LTE, CompareOp.LT, CompareOp.EQ];
    if (index >= 0 && index < list.length) {
      return list[index];
    }
    return CompareOp.GTE;
  }

  // ===================== 条件编辑 =====================

  private replaceCondition(index: number, next: Comparator | null): void {
    const list: Comparator[] = [];
    for (let i = 0; i < this.conditions.length; i++) {
      if (i === index) {
        if (next !== null) {
          list.push(next);
        }
      } else {
        list.push(this.conditions[i]);
      }
    }
    this.conditions = list;
    this.refreshWarnings();
  }

  private setConditionMetric(index: number, optionIndex: number): void {
    if (index < 0 || index >= this.conditions.length) {
      return;
    }
    const cond = this.conditions[index];
    const metric = this.metricAt(optionIndex);
    this.replaceCondition(index, new Comparator(metric, cond.op, EnvSpec.clamp(metric, cond.value)));
  }

  private setConditionOp(index: number, optionIndex: number): void {
    if (index < 0 || index >= this.conditions.length) {
      return;
    }
    const cond = this.conditions[index];
    this.replaceCondition(index, new Comparator(cond.metric, this.opAt(optionIndex), cond.value));
  }

  private setConditionValue(index: number, value: number): void {
    if (index < 0 || index >= this.conditions.length) {
      return;
    }
    const cond = this.conditions[index];
    this.replaceCondition(index, new Comparator(cond.metric, cond.op, EnvSpec.clamp(cond.metric, value)));
  }

  private addCondition(): void {
    if (this.conditions.length >= 3) {
      return;
    }
    const list = this.cloneConditions(this.conditions);
    list.push(new Comparator(MetricType.TEMPERATURE, CompareOp.GTE, 26));
    this.conditions = list;
    this.refreshWarnings();
  }

  private removeCondition(index: number): void {
    if (this.conditions.length <= 1) {
      return;
    }
    const list = this.cloneConditions(this.conditions);
    list.splice(index, 1);
    this.conditions = list;
    this.refreshWarnings();
  }

  // ===================== 动作编辑 =====================

  private deviceAt(index: number): DeviceState {
    if (index >= 0 && index < this.store.devices.length) {
      return this.store.devices[index];
    }
    return new DeviceState();
  }

  private replaceAction(index: number, next: RuleAction): void {
    const list: RuleAction[] = [];
    for (let i = 0; i < this.actions.length; i++) {
      if (i === index) {
        list.push(next);
      } else {
        list.push(this.actions[i]);
      }
    }
    this.actions = list;
    this.refreshWarnings();
  }

  private setActionDevice(index: number, optionIndex: number): void {
    if (index < 0 || index >= this.actions.length) {
      return;
    }
    const device = this.deviceAt(optionIndex);
    const props = propertiesOf(device.type);
    const property = props.length > 0 ? props[0] : DeviceProperty.POWER;
    this.replaceAction(index, new RuleAction(device.id, property, defaultValueOf(property)));
  }

  private setActionProperty(index: number, optionIndex: number): void {
    if (index < 0 || index >= this.actions.length) {
      return;
    }
    const action = this.actions[index];
    const device = this.deviceAt(this.deviceIndexOf(action.deviceId));
    const props = propertiesOf(device.type);
    let property = DeviceProperty.POWER;
    if (optionIndex >= 0 && optionIndex < props.length) {
      property = props[optionIndex];
    }
    this.replaceAction(index, new RuleAction(action.deviceId, property, defaultValueOf(property)));
  }

  private deviceIndexOf(deviceId: string): number {
    for (let i = 0; i < this.store.devices.length; i++) {
      if (this.store.devices[i].id === deviceId) {
        return i;
      }
    }
    return 0;
  }

  private setActionValue(index: number, valueText: string): void {
    if (index < 0 || index >= this.actions.length) {
      return;
    }
    const action = this.actions[index];
    this.replaceAction(index, new RuleAction(action.deviceId, action.property, valueText));
  }

  private addAction(): void {
    if (this.actions.length >= 3) {
      return;
    }
    const device = this.deviceAt(0);
    const props = propertiesOf(device.type);
    const property = props.length > 0 ? props[0] : DeviceProperty.POWER;
    const list = this.cloneActions(this.actions);
    list.push(new RuleAction(device.id, property, defaultValueOf(property)));
    this.actions = list;
    this.refreshWarnings();
  }

  private removeAction(index: number): void {
    if (this.actions.length <= 1) {
      return;
    }
    const list = this.cloneActions(this.actions);
    list.splice(index, 1);
    this.actions = list;
    this.refreshWarnings();
  }

  // ===================== 保存 =====================

  private shake(): void {
    animateTo({ duration: 60, curve: Curve.Linear }, () => {
      this.shakeX = -8;
    });
    setTimeout(() => {
      animateTo({ duration: 80, curve: Curve.Linear }, () => {
        this.shakeX = 8;
      });
    }, 70);
    setTimeout(() => {
      animateTo({ duration: 80, curve: Curve.Linear }, () => {
        this.shakeX = 0;
      });
    }, 170);
  }

  private async save(): Promise<void> {
    if (this.saving) {
      return;
    }
    this.saving = true;
    const result: ValidationResult = await this.store.saveRule(this.draftRule());
    this.saving = false;
    if (!result.ok) {
      this.errors = result.errors;
      this.shake();
      return;
    }
    this.errors = [];
    this.store.showToast('规则已保存');
    this.pathStack.pop();
  }

  // ===================== 视图 =====================

  private conditionPreview(): string {
    return Fmt.conditionSummary(this.draftRule());
  }

  private actionPreview(): string {
    return ruleActionSummary(this.draftRule(), this.store.devices);
  }

  @Builder
  TopBar() {
    Row({ space: Space.M }) {
      Column() {
        Image($r('app.media.ic_arrow_left'))
          .width(20)
          .height(20)
          .fillColor(this.theme.textPrimary)
      }
      .width(44)
      .height(44)
      .borderRadius(Radius.PILL)
      .backgroundColor(this.theme.surface)
      .border({ width: 1, color: this.theme.stroke })
      .justifyContent(FlexAlign.Center)
      .onClick(() => {
        this.pathStack.pop();
      })

      Column({ space: Space.XS }) {
        Text(this.isNew ? '新建规则' : '编辑规则')
          .fontSize(FontS.H2)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.theme.textPrimary)
        Text(this.isNew ? '组合环境条件与设备动作' : '修改后保存立即生效')
          .fontSize(FontS.MICRO)
          .fontColor(this.theme.textTertiary)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      Button({ type: ButtonType.Normal, stateEffect: true }) {
        Row({ space: Space.XS }) {
          if (this.saving) {
            LoadingProgress()
              .width(14)
              .height(14)
              .color(this.theme.textInverse)
          }
          Text(this.saving ? '保存中…' : '保存')
            .fontSize(FontS.CAPTION)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.theme.textInverse)
        }
        .alignItems(VerticalAlign.Center)
      }
      .height(40)
      .padding({ left: Space.L, right: Space.L })
      .borderRadius(Radius.BUTTON)
      .backgroundColor(this.theme.primary)
      .enabled(!this.saving)
      .onClick(() => {
        this.save();
      })
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  BasicSection() {
    GlassCard({
      palette: this.theme,
      contentPadding: Space.XL,
      radius: Radius.CARD,
      tinted: false,
      active: false,
      onTap: () => {
      }
    }) {
      Column({ space: Space.L }) {
        SectionHeader({
          palette: this.theme,
          title: '基础信息',
          subtitle: '名称不超过 20 字；优先级 1–10，数字越大越优先',
          actionText: '',
          onAction: () => {
          }
        })

        Column({ space: Space.S }) {
          Text('规则名称')
            .fontSize(FontS.CAPTION)
            .fontColor(this.theme.textSecondary)
          TextInput({ text: this.name, placeholder: '例如：闷热除湿' })
            .fontSize(FontS.BODY)
            .fontColor(this.theme.textPrimary)
            .placeholderColor(this.theme.textTertiary)
            .placeholderFont({ size: FontS.CAPTION })
            .height(48)
            .borderRadius(Radius.INPUT)
            .backgroundColor(this.theme.surfaceStrong)
            .padding({ left: Space.L, right: Space.L })
            .maxLength(20)
            .onChange((value: string) => {
              this.name = value;
              if (this.errors.length > 0) {
                this.errors = [];
              }
            })
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)

        Row({ space: Space.M }) {
          Column({ space: Space.XS }) {
            Text('优先级')
              .fontSize(FontS.CAPTION)
              .fontColor(this.theme.textSecondary)
            Text('优先级高者先执行，冲突时胜出')
              .fontSize(FontS.MICRO)
              .fontColor(this.theme.textTertiary)
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          ValueStepper({
            palette: this.theme,
            value: this.priority,
            min: 1,
            max: 10,
            step: 1,
            unit: '',
            onChanged: (value: number) => {
              this.priority = Math.round(value);
              this.refreshWarnings();
            }
          })
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        Row({ space: Space.M }) {
          Column({ space: Space.XS }) {
            Text('启用规则')
              .fontSize(FontS.CAPTION)
              .fontColor(this.theme.textSecondary)
            Text('停用后不参与联动，但保留在规则中心')
              .fontSize(FontS.MICRO)
              .fontColor(this.theme.textTertiary)
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          Toggle({ type: ToggleType.Switch, isOn: this.ruleEnabled })
            .selectedColor(this.theme.primary)
            .switchPointColor(this.theme.textInverse)
            .onChange((isOn: boolean) => {
              this.ruleEnabled = isOn;
              this.refreshWarnings();
            })
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
  }

  @Builder
  ConditionSection() {
    GlassCard({
      palette: this.theme,
      contentPadding: Space.XL,
      radius: Radius.CARD,
      tinted: false,
      active: false,
      onTap: () => {
      }
    }) {
      Column({ space: Space.L }) {
        SectionHeader({
          palette: this.theme,
          title: '触发条件',
          subtitle: '1–3 个条件；全部满足（ALL）或任一满足（ANY）即触发',
          actionText: '',
          onAction: () => {
          }
        })

        Segmented({
          palette: this.theme,
          options: ['全部满足 ALL', '任一满足 ANY'],
          selectedIndex: this.matchMode === MatchMode.ANY ? 1 : 0,
          onSelect: (index: number) => {
            this.matchMode = index === 1 ? MatchMode.ANY : MatchMode.ALL;
            this.refreshWarnings();
          }
        })

        Column({ space: Space.M }) {
          ConditionRow({
            palette: this.theme,
            cond: this.conditions[0],
            rowIndex: 0,
            conditionCount: this.conditions.length,
            onMetric: (rowIndex: number, optionIndex: number) => {
              this.setConditionMetric(rowIndex, optionIndex);
            },
            onOp: (rowIndex: number, optionIndex: number) => {
              this.setConditionOp(rowIndex, optionIndex);
            },
            onValue: (rowIndex: number, value: number) => {
              this.setConditionValue(rowIndex, value);
            },
            onDelete: (rowIndex: number) => {
              this.removeCondition(rowIndex);
            }
          })
          if (this.conditions.length > 1) {
            ConditionRow({
              palette: this.theme,
              cond: this.conditions[1],
              rowIndex: 1,
              conditionCount: this.conditions.length,
              onMetric: (rowIndex: number, optionIndex: number) => {
                this.setConditionMetric(rowIndex, optionIndex);
              },
              onOp: (rowIndex: number, optionIndex: number) => {
                this.setConditionOp(rowIndex, optionIndex);
              },
              onValue: (rowIndex: number, value: number) => {
                this.setConditionValue(rowIndex, value);
              },
              onDelete: (rowIndex: number) => {
                this.removeCondition(rowIndex);
              }
            })
          }
          if (this.conditions.length > 2) {
            ConditionRow({
              palette: this.theme,
              cond: this.conditions[2],
              rowIndex: 2,
              conditionCount: this.conditions.length,
              onMetric: (rowIndex: number, optionIndex: number) => {
                this.setConditionMetric(rowIndex, optionIndex);
              },
              onOp: (rowIndex: number, optionIndex: number) => {
                this.setConditionOp(rowIndex, optionIndex);
              },
              onValue: (rowIndex: number, value: number) => {
                this.setConditionValue(rowIndex, value);
              },
              onDelete: (rowIndex: number) => {
                this.removeCondition(rowIndex);
              }
            })
          }
        }
        .width('100%')

        Button({ type: ButtonType.Normal, stateEffect: true }) {
          Row({ space: Space.XS }) {
            Image($r('app.media.ic_plus'))
              .width(14)
              .height(14)
              .fillColor(this.conditions.length >= 3 ? this.theme.textTertiary : this.theme.primary)
            Text(this.conditions.length >= 3 ? '最多 3 个条件' : '添加条件')
              .fontSize(FontS.CAPTION)
              .fontColor(this.conditions.length >= 3 ? this.theme.textTertiary : this.theme.primary)
          }
          .alignItems(VerticalAlign.Center)
        }
        .height(40)
        .width('100%')
        .borderRadius(Radius.BUTTON)
        .backgroundColor(this.theme.primarySoft)
        .enabled(this.conditions.length < 3)
        .onClick(() => {
          this.addCondition();
        })

        Text('条件预览：' + this.conditionPreview())
          .fontSize(FontS.MICRO)
          .fontColor(this.theme.textSecondary)
          .width('100%')
          .lineHeight(18)
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
  }

  @Builder
  ActionSection() {
    GlassCard({
      palette: this.theme,
      contentPadding: Space.XL,
      radius: Radius.CARD,
      tinted: false,
      active: false,
      onTap: () => {
      }
    }) {
      Column({ space: Space.L }) {
        SectionHeader({
          palette: this.theme,
          title: '执行动作',
          subtitle: '1–3 个动作；同设备同属性被多规则写入时按优先级裁决',
          actionText: '',
          onAction: () => {
          }
        })

        Column({ space: Space.M }) {
          ActionRow({
            palette: this.theme,
            action: this.actions[0],
            rowIndex: 0,
            actionCount: this.actions.length,
            devices: this.store.devices,
            onDevice: (rowIndex: number, optionIndex: number) => {
              this.setActionDevice(rowIndex, optionIndex);
            },
            onProperty: (rowIndex: number, optionIndex: number) => {
              this.setActionProperty(rowIndex, optionIndex);
            },
            onValue: (rowIndex: number, valueText: string) => {
              this.setActionValue(rowIndex, valueText);
            },
            onDelete: (rowIndex: number) => {
              this.removeAction(rowIndex);
            }
          })
          if (this.actions.length > 1) {
            ActionRow({
              palette: this.theme,
              action: this.actions[1],
              rowIndex: 1,
              actionCount: this.actions.length,
              devices: this.store.devices,
              onDevice: (rowIndex: number, optionIndex: number) => {
                this.setActionDevice(rowIndex, optionIndex);
              },
              onProperty: (rowIndex: number, optionIndex: number) => {
                this.setActionProperty(rowIndex, optionIndex);
              },
              onValue: (rowIndex: number, valueText: string) => {
                this.setActionValue(rowIndex, valueText);
              },
              onDelete: (rowIndex: number) => {
                this.removeAction(rowIndex);
              }
            })
          }
          if (this.actions.length > 2) {
            ActionRow({
              palette: this.theme,
              action: this.actions[2],
              rowIndex: 2,
              actionCount: this.actions.length,
              devices: this.store.devices,
              onDevice: (rowIndex: number, optionIndex: number) => {
                this.setActionDevice(rowIndex, optionIndex);
              },
              onProperty: (rowIndex: number, optionIndex: number) => {
                this.setActionProperty(rowIndex, optionIndex);
              },
              onValue: (rowIndex: number, valueText: string) => {
                this.setActionValue(rowIndex, valueText);
              },
              onDelete: (rowIndex: number) => {
                this.removeAction(rowIndex);
              }
            })
          }
        }
        .width('100%')

        Button({ type: ButtonType.Normal, stateEffect: true }) {
          Row({ space: Space.XS }) {
            Image($r('app.media.ic_plus'))
              .width(14)
              .height(14)
              .fillColor(this.actions.length >= 3 ? this.theme.textTertiary : this.theme.secondary)
            Text(this.actions.length >= 3 ? '最多 3 个动作' : '添加动作')
              .fontSize(FontS.CAPTION)
              .fontColor(this.actions.length >= 3 ? this.theme.textTertiary : this.theme.secondary)
          }
          .alignItems(VerticalAlign.Center)
        }
        .height(40)
        .width('100%')
        .borderRadius(Radius.BUTTON)
        .backgroundColor(this.theme.secondarySoft)
        .enabled(this.actions.length < 3)
        .onClick(() => {
          this.addAction();
        })

        Text('动作预览：' + this.actionPreview())
          .fontSize(FontS.MICRO)
          .fontColor(this.theme.textSecondary)
          .width('100%')
          .lineHeight(18)
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
  }

  @Builder
  PrecheckSection() {
    GlassCard({
      palette: this.theme,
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
            .fillColor(this.warnings.length > 0 ? this.theme.warning : this.theme.success)
          Text('冲突预检')
            .fontSize(FontS.H3)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.theme.textPrimary)
          Text('保存前检查与其他启用规则的属性写冲突')
            .fontSize(FontS.MICRO)
            .fontColor(this.theme.textTertiary)
            .layoutWeight(1)
            .textAlign(TextAlign.End)
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        if (this.warnings.length === 0) {
          Row({ space: Space.S }) {
            Image($r('app.media.ic_check'))
              .width(14)
              .height(14)
              .fillColor(this.theme.success)
            Text('未检测到与其他启用规则的属性写冲突')
              .fontSize(FontS.CAPTION)
              .fontColor(this.theme.textSecondary)
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)
        } else {
          Column({ space: Space.S }) {
            ForEach(this.warnings, (warning: string, index: number) => {
              Row({ space: Space.S }) {
                Image($r('app.media.ic_warning'))
                  .width(14)
                  .height(14)
                  .fillColor(this.theme.warning)
                Text(warning)
                  .fontSize(FontS.MICRO)
                  .fontColor(this.theme.warning)
                  .layoutWeight(1)
                  .lineHeight(18)
              }
              .width('100%')
              .alignItems(VerticalAlign.Top)
              .padding(Space.M)
              .borderRadius(Radius.INPUT)
              .backgroundColor(this.theme.warningSoft)
              .border({ width: 1, color: this.theme.warning })
            }, (warning: string, index: number) => 'warn_' + index.toString() + '_' + warning)
          }
          .width('100%')
        }
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
  }

  @Builder
  BottomBar() {
    Column({ space: Space.S }) {
      if (this.errors.length > 0) {
        Column({ space: Space.XS }) {
          ForEach(this.errors, (error: string, index: number) => {
            Row({ space: Space.XS }) {
              Image($r('app.media.ic_warning'))
                .width(12)
                .height(12)
                .fillColor(this.theme.danger)
              Text(error)
                .fontSize(FontS.MICRO)
                .fontColor(this.theme.danger)
                .layoutWeight(1)
            }
            .width('100%')
            .alignItems(VerticalAlign.Center)
          }, (error: string, index: number) => 'err_' + index.toString() + '_' + error)
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
      }

      Button({ type: ButtonType.Normal, stateEffect: true }) {
        Row({ space: Space.S }) {
          if (this.saving) {
            LoadingProgress()
              .width(18)
              .height(18)
              .color(this.theme.textInverse)
          } else {
            Image($r('app.media.ic_check'))
              .width(16)
              .height(16)
              .fillColor(this.theme.textInverse)
          }
          Text(this.saving ? '保存中…' : '保存规则')
            .fontSize(FontS.BODY)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.theme.textInverse)
        }
        .alignItems(VerticalAlign.Center)
      }
      .width('100%')
      .height(52)
      .borderRadius(Radius.BUTTON)
      .linearGradient({
        angle: 90,
        colors: [[this.theme.primaryDeep, 0.0], [this.theme.primary, 1.0]]
      })
      .shadow({ radius: 24, color: this.theme.glow, offsetY: 10 })
      .translate({ x: this.shakeX })
      .enabled(!this.saving)
      .onClick(() => {
        this.save();
      })
    }
    .width('100%')
    .padding({ left: Space.PAGE, right: Space.PAGE, top: Space.M, bottom: Space.XXL })
    .backgroundColor(this.theme.bgTop)
    .border({ width: 1, color: this.theme.stroke })
  }

  build() {
    NavDestination() {
      Column() {
        this.TopBar()
        Scroll() {
          Column({ space: Space.L }) {
            this.BasicSection()
            this.ConditionSection()
            this.ActionSection()
            this.PrecheckSection()
            Text('')
              .width('100%')
              .height(Space.XL)
          }
          .width('100%')
          .padding({ left: Space.PAGE, right: Space.PAGE, top: Space.S })
        }
        .layoutWeight(1)
        .width('100%')
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)

        this.BottomBar()
      }
      .width('100%')
      .height('100%')
      .padding({ top: Space.M })
      .linearGradient({
        angle: 160,
        colors: [[this.theme.bgTop, 0.0], [this.theme.bgBottom, 1.0]]
      })
    }
    .hideTitleBar(true)
    .backgroundColor(this.theme.bgTop)
    .onBackPressed(() => {
      this.pathStack.pop();
      return true;
    })
  }
}

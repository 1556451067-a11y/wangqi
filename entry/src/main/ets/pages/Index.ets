import { common } from '@kit.AbilityKit';
import { AppTheme, FontS, Motion, Palette, Radius, RouteName, Space } from '../common/Theme';
import { DeviceProperty, DeviceState } from '../model/Device';
import { ExecutionPlan } from '../model/Rule';
import { AppStore } from '../viewmodel/AppStore';
import { HomeView } from '../view/HomeView';
import { RulesView } from '../view/RulesView';
import { ScenarioView } from '../view/ScenarioView';
import { LogsView } from '../view/LogsView';
import { AboutView } from '../view/AboutView';
import { RuleEditorPage } from './RuleEditorPage';
import { BottomNav } from '../components/BottomNav';
import { ToastView } from '../components/ToastView';
import { TraceSheet } from '../components/TraceSheet';
import { DeviceSheet } from '../components/DeviceSheet';
import { ConfirmAction, ConfirmDialog, ConfirmRequest } from '../components/ConfirmDialog';

/**
 * 应用唯一入口：
 * Navigation + 自绘玻璃底栏 5 Tab（控制台/规则/场景/日志/关于），
 * NavDestination 承载规则编辑器；全局浮层（设备面板/轨迹/确认弹窗/Toast）统一在此渲染，
 * 保证弹层覆盖底部导航；aboutToAppear 中 await AppStore.init 并显示骨架屏。
 */
@Entry
@ComponentV2
struct Index {
  @Local store: AppStore = AppStore.instance();
  @Local theme: Palette = AppTheme.dark();
  @Local currentTab: number = 0;
  @Local pathStack: NavPathStack = new NavPathStack();
  @Local editorRuleId: string = '';
  @Local sheetOpen: boolean = false;
  @Local sheetDeviceId: string = '';
  @Local traceOpen: boolean = false;
  @Local tracePlan: ExecutionPlan = new ExecutionPlan();
  @Local confirmOpen: boolean = false;
  @Local confirm: ConfirmRequest = new ConfirmRequest();

  aboutToAppear(): void {
    this.theme = AppTheme.of(this.store.themeMode);
    this.bootstrap();
  }

  @Monitor('store.themeMode')
  onThemeModeChanged(): void {
    this.theme = AppTheme.of(this.store.themeMode);
  }

  private async bootstrap(): Promise<void> {
    const context = getContext(this) as common.UIAbilityContext;
    try {
      await this.store.init(context);
    } catch (err) {
      // init 内部已降级并写 dbError，这里仅保证首屏不卡在骨架
    }
    this.theme = AppTheme.of(this.store.themeMode);
  }

  /** 每次 build 直接由 store.themeMode 派生，保证主题即时生效 */
  private palette(): Palette {
    return AppTheme.of(this.store.themeMode);
  }

  private switchTab(index: number): void {
    if (index === this.currentTab) {
      return;
    }
    animateTo({ duration: Motion.NORMAL, curve: Curve.EaseOut }, () => {
      this.currentTab = index;
    });
  }

  private switchTheme(): void {
    animateTo({ duration: Motion.NORMAL, curve: Curve.EaseOut }, () => {
      this.store.toggleTheme();
      this.theme = AppTheme.of(this.store.themeMode);
    });
  }

  private openEditor(ruleId: string): void {
    this.editorRuleId = ruleId;
    this.pathStack.pushPathByName(RouteName.RULE_EDITOR, ruleId);
  }

  private openDevice(deviceId: string): void {
    this.sheetDeviceId = deviceId;
    animateTo({ duration: Motion.NORMAL, curve: Curve.EaseOut }, () => {
      this.sheetOpen = true;
    });
  }

  private closeDevice(): void {
    animateTo({ duration: Motion.FAST, curve: Curve.EaseOut }, () => {
      this.sheetOpen = false;
    });
  }

  private sheetDevice(): DeviceState {
    const device = this.store.getDevice(this.sheetDeviceId);
    return device === null ? new DeviceState() : device;
  }

  private applyDeviceProperty(property: DeviceProperty, value: string): void {
    this.store.refreshDevice(this.sheetDeviceId, (d: DeviceState) => {
      d.writeProperty(property, value);
      d.updatedAt = Date.now();
    });
  }

  private toggleDevicePower(deviceId: string, on: boolean): void {
    this.store.refreshDevice(deviceId, (d: DeviceState) => {
      d.power = on;
      d.updatedAt = Date.now();
    });
  }

  private setCurtainPercent(deviceId: string, percent: number): void {
    this.store.refreshDevice(deviceId, (d: DeviceState) => {
      d.openPercent = percent;
      d.updatedAt = Date.now();
    });
  }

  private openTrace(plan: ExecutionPlan): void {
    this.tracePlan = plan;
    animateTo({ duration: Motion.NORMAL, curve: Curve.EaseOut }, () => {
      this.traceOpen = true;
    });
  }

  private closeTrace(): void {
    animateTo({ duration: Motion.FAST, curve: Curve.EaseOut }, () => {
      this.traceOpen = false;
    });
  }

  private askConfirm(request: ConfirmRequest): void {
    this.confirm = request;
    animateTo({ duration: Motion.NORMAL, curve: Curve.EaseOut }, () => {
      this.confirmOpen = true;
    });
  }

  private cancelConfirm(): void {
    animateTo({ duration: Motion.FAST, curve: Curve.EaseOut }, () => {
      this.confirmOpen = false;
    });
  }

  private async runConfirm(): Promise<void> {
    const request = this.confirm;
    animateTo({ duration: Motion.FAST, curve: Curve.EaseOut }, () => {
      this.confirmOpen = false;
    });
    if (request.action === ConfirmAction.DELETE_RULE) {
      await this.store.deleteRule(request.payload);
      this.store.showToast('规则已删除');
    } else if (request.action === ConfirmAction.CLEAR_LOGS) {
      await this.store.clearLogs();
      this.store.showToast('执行日志已清空');
    } else if (request.action === ConfirmAction.RESET_ALL) {
      await this.store.resetAll();
      this.store.showToast('已重置为默认数据');
    }
  }

  @Builder
  PageMap(name: string) {
    if (name === RouteName.RULE_EDITOR) {
      RuleEditorPage({
        store: this.store,
        pathStack: this.pathStack,
        ruleId: this.editorRuleId
      })
    }
  }

  @Builder
  DbErrorBar() {
    Row({ space: Space.S }) {
      Image($r('app.media.ic_warning'))
        .width(14)
        .height(14)
        .fillColor(this.palette().warning)
      Text('数据库降级模式：' + this.store.dbError)
        .fontSize(FontS.MICRO)
        .fontColor(this.palette().warning)
        .layoutWeight(1)
        .maxLines(2)
    }
    .width('100%')
    .padding({ left: Space.PAGE, right: Space.PAGE, top: Space.S, bottom: Space.S })
    .backgroundColor(this.palette().warningSoft)
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  SkeletonView() {
    Column({ space: Space.L }) {
      Row({ space: Space.M }) {
        Text('')
          .width(120)
          .height(24)
          .borderRadius(Radius.CHIP)
          .backgroundColor(this.palette().surfaceStrong)
        Text('')
          .layoutWeight(1)
          .height(24)
          .borderRadius(Radius.CHIP)
          .backgroundColor(this.palette().surface)
      }
      .width('100%')

      Text('')
        .width('100%')
        .height(150)
        .borderRadius(Radius.HERO)
        .backgroundColor(this.palette().surface)

      Text('')
        .width('100%')
        .height(230)
        .borderRadius(Radius.CARD)
        .backgroundColor(this.palette().surface)

      Row({ space: Space.M }) {
        Text('')
          .layoutWeight(1)
          .height(64)
          .borderRadius(Radius.CARD)
          .backgroundColor(this.palette().surface)
        Text('')
          .layoutWeight(1)
          .height(64)
          .borderRadius(Radius.CARD)
          .backgroundColor(this.palette().surface)
      }
      .width('100%')

      Row({ space: Space.S }) {
        LoadingProgress()
          .width(18)
          .height(18)
          .color(this.palette().primary)
        Text('正在载入栖居实验室…')
          .fontSize(FontS.CAPTION)
          .fontColor(this.palette().textSecondary)
      }
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .height('100%')
    .padding({ left: Space.PAGE, right: Space.PAGE, top: Space.XL })
  }

  @Builder
  MainContent() {
    Column() {
      if (this.currentTab === 0) {
        HomeView({
          store: this.store,
          palette: this.palette(),
          onOpenDevice: (deviceId: string) => {
            this.openDevice(deviceId);
          },
          onToggleDevice: (deviceId: string, on: boolean) => {
            this.toggleDevicePower(deviceId, on);
          },
          onDeviceSlider: (deviceId: string, percent: number) => {
            this.setCurtainPercent(deviceId, percent);
          },
          onOpenTrace: (plan: ExecutionPlan) => {
            this.openTrace(plan);
          },
          onToggleTheme: () => {
            this.switchTheme();
          },
          onOpenAbout: () => {
            this.switchTab(4);
          }
        })
      } else if (this.currentTab === 1) {
        RulesView({
          store: this.store,
          palette: this.palette(),
          onNew: () => {
            this.openEditor('');
          },
          onEdit: (ruleId: string) => {
            this.openEditor(ruleId);
          },
          onOpenTrace: (plan: ExecutionPlan) => {
            this.openTrace(plan);
          },
          onAskConfirm: (request: ConfirmRequest) => {
            this.askConfirm(request);
          }
        })
      } else if (this.currentTab === 2) {
        ScenarioView({
          store: this.store,
          palette: this.palette(),
          onOpenTrace: (plan: ExecutionPlan) => {
            this.openTrace(plan);
          }
        })
      } else if (this.currentTab === 3) {
        LogsView({
          store: this.store,
          palette: this.palette(),
          onAskConfirm: (request: ConfirmRequest) => {
            this.askConfirm(request);
          }
        })
      } else {
        AboutView({
          store: this.store,
          palette: this.palette(),
          onAskConfirm: (request: ConfirmRequest) => {
            this.askConfirm(request);
          },
          onToggleTheme: () => {
            this.switchTheme();
          }
        })
      }
    }
    .width('100%')
    .layoutWeight(1)
  }

  build() {
    Stack({ alignContent: Alignment.Top }) {
      Navigation(this.pathStack) {
        Column() {
          if (this.store.loading) {
            this.SkeletonView()
          } else {
            if (this.store.dbError.length > 0) {
              this.DbErrorBar()
            }
            this.MainContent()
            Column() {
              BottomNav({
                palette: this.palette(),
                current: this.currentTab,
                onSelect: (index: number) => {
                  this.switchTab(index);
                }
              })
            }
            .width('100%')
            .padding({ left: Space.PAGE, right: Space.PAGE, top: Space.XS, bottom: Space.S })
          }
        }
        .width('100%')
        .height('100%')
      }
      .hideTitleBar(true)
      .mode(NavigationMode.Stack)
      .navDestination(this.PageMap)
      .width('100%')
      .height('100%')

      if (this.sheetOpen) {
        DeviceSheet({
          palette: this.palette(),
          device: this.sheetDevice(),
          onClose: () => {
            this.closeDevice();
          },
          onSet: (property: DeviceProperty, value: string) => {
            this.applyDeviceProperty(property, value);
          }
        })
      }

      if (this.traceOpen) {
        TraceSheet({
          palette: this.palette(),
          plan: this.tracePlan,
          onClose: () => {
            this.closeTrace();
          }
        })
      }

      if (this.confirmOpen) {
        ConfirmDialog({
          palette: this.palette(),
          title: this.confirm.title,
          message: this.confirm.message,
          confirmText: this.confirm.confirmText,
          danger: this.confirm.danger,
          onConfirm: () => {
            this.runConfirm();
          },
          onCancel: () => {
            this.cancelConfirm();
          }
        })
      }

      if (this.store.toastMessage.length > 0) {
        Column() {
          ToastView({
            palette: this.palette(),
            message: this.store.toastMessage,
            tone: 'primary'
          })
        }
        .width('100%')
        .padding({ left: Space.PAGE, right: Space.PAGE, top: 64 })
        .alignItems(HorizontalAlign.Center)
      }
    }
    .width('100%')
    .height('100%')
    .linearGradient({
      angle: 160,
      colors: [[this.palette().bgTop, 0.0], [this.palette().bgBottom, 1.0]]
    })
  }
}

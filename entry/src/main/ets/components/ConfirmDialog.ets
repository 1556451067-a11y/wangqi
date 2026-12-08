import { AppTheme, FontS, Motion, Palette, Radius, Space } from '../common/Theme';

/** 危险/重要操作确认弹窗（居中 + 遮罩，点击遮罩取消） */
@ComponentV2
export struct ConfirmDialog {
  @Param palette: Palette = AppTheme.dark();
  @Param title: string = '';
  @Param message: string = '';
  @Param confirmText: string = '确认';
  @Param cancelText: string = '取消';
  @Param danger: boolean = false;
  @Event onConfirm: () => void;
  @Event onCancel: () => void;

  build() {
    Stack({ alignContent: Alignment.Center }) {
      Text('')
        .width('100%')
        .height('100%')
        .backgroundColor(this.palette.shadow)
        .onClick(() => {
          this.onCancel();
        })

      Column({ space: Space.XL }) {
        Column({ space: Space.M }) {
          if (this.danger) {
            Column() {
              Image($r('app.media.ic_warning'))
                .width(26)
                .height(26)
                .fillColor(this.palette.danger)
            }
            .width(56)
            .height(56)
            .borderRadius(Radius.PILL)
            .backgroundColor(this.palette.dangerSoft)
            .justifyContent(FlexAlign.Center)
          }
          Text(this.title)
            .fontSize(FontS.H3)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.palette.textPrimary)
            .textAlign(TextAlign.Center)
            .width('100%')
          Text(this.message)
            .fontSize(FontS.CAPTION)
            .fontColor(this.palette.textSecondary)
            .textAlign(TextAlign.Center)
            .width('100%')
            .lineHeight(20)
        }
        .alignItems(HorizontalAlign.Center)
        .width('100%')

        Row({ space: Space.M }) {
          Button(this.cancelText, { type: ButtonType.Normal, stateEffect: true })
            .fontSize(FontS.BODY)
            .fontColor(this.palette.textPrimary)
            .backgroundColor(this.palette.surfaceStrong)
            .borderRadius(Radius.BUTTON)
            .height(44)
            .layoutWeight(1)
            .onClick(() => {
              this.onCancel();
            })
          Button(this.confirmText, { type: ButtonType.Normal, stateEffect: true })
            .fontSize(FontS.BODY)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.danger ? this.palette.textInverse : this.palette.textInverse)
            .backgroundColor(this.danger ? this.palette.danger : this.palette.primary)
            .borderRadius(Radius.BUTTON)
            .height(44)
            .layoutWeight(1)
            .onClick(() => {
              this.onConfirm();
            })
        }
        .width('100%')
      }
      .width('84%')
      .padding(Space.XXL)
      .borderRadius(Radius.HERO)
      .backgroundColor(this.palette.bgElevated)
      .border({ width: 1, color: this.palette.strokeStrong })
      .shadow({ radius: Motion.NORMAL, color: this.palette.shadow, offsetY: Space.M })
    }
    .width('100%')
    .height('100%')
    .transition(TransitionEffect.OPACITY.combine(TransitionEffect.scale({ x: 0.94, y: 0.94 })))
  }
}

/** 确认动作编码（Index 统一处理弹窗动作） */
export class ConfirmAction {
  static readonly DELETE_RULE: string = 'deleteRule';
  static readonly CLEAR_LOGS: string = 'clearLogs';
  static readonly RESET_ALL: string = 'resetAll';
}

/** 一次确认请求：由页面发起、Index 统一渲染弹窗并执行 */
export class ConfirmRequest {
  title: string = '';
  message: string = '';
  confirmText: string = '确认';
  danger: boolean = true;
  action: string = '';
  payload: string = '';

  constructor(title: string = '', message: string = '', confirmText: string = '确认',
    danger: boolean = true, action: string = '', payload: string = '') {
    this.title = title;
    this.message = message;
    this.confirmText = confirmText;
    this.danger = danger;
    this.action = action;
    this.payload = payload;
  }
}

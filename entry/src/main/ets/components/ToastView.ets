import { AppTheme, FontS, Palette, Radius, Space } from '../common/Theme';

/** 顶部轻提示：淡入 + 上浮出现，2s 后由 Store 清空后自动淡出 */
@ComponentV2
export struct ToastView {
  @Param palette: Palette = AppTheme.dark();
  @Param message: string = '';
  @Param tone: string = 'primary';

  private toneColor(): string {
    if (this.tone === 'success') {
      return this.palette.success;
    }
    if (this.tone === 'warning') {
      return this.palette.warning;
    }
    if (this.tone === 'danger') {
      return this.palette.danger;
    }
    return this.palette.primary;
  }

  build() {
    Row({ space: Space.S }) {
      if (this.tone === 'success') {
        Image($r('app.media.ic_check'))
          .width(16)
          .height(16)
          .fillColor(this.toneColor())
      } else if (this.tone === 'warning') {
        Image($r('app.media.ic_warning'))
          .width(16)
          .height(16)
          .fillColor(this.toneColor())
      } else {
        Image($r('app.media.ic_spark'))
          .width(16)
          .height(16)
          .fillColor(this.toneColor())
      }
      Text(this.message)
        .fontSize(FontS.CAPTION)
        .fontColor(this.palette.textPrimary)
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .layoutWeight(1)
    }
    .padding({ left: Space.L, right: Space.L, top: Space.M, bottom: Space.M })
    .backgroundColor(this.palette.surfaceStrong)
    .borderRadius(Radius.PILL)
    .border({ width: 1, color: this.palette.strokeStrong })
    .backdropBlur(30)
    .shadow({ radius: 16, color: this.palette.shadow, offsetY: Space.S })
    .constraintSize({ maxWidth: '86%' })
    .transition(TransitionEffect.OPACITY.combine(TransitionEffect.translate({ y: -12 })))
  }
}

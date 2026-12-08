import { AppTheme, FontS, Palette, Radius, Space } from '../common/Theme';

/** 空态：图标 + 标题 + 说明 + 可选行动按钮（规则为空、日志为空、筛选无结果等） */
@ComponentV2
export struct EmptyState {
  @Param palette: Palette = AppTheme.dark();
  @Param icon: Resource = $r('app.media.ic_spark');
  @Param title: string = '';
  @Param description: string = '';
  @Param actionText: string = '';
  @Event onAction: () => void;

  build() {
    Column({ space: Space.L }) {
      Column() {
        Image(this.icon)
          .width(32)
          .height(32)
          .fillColor(this.palette.primary)
      }
      .width(88)
      .height(88)
      .borderRadius(Radius.PILL)
      .backgroundColor(this.palette.primarySoft)
      .border({ width: 1, color: this.palette.stroke })
      .justifyContent(FlexAlign.Center)

      Column({ space: Space.S }) {
        Text(this.title)
          .fontSize(FontS.H3)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.palette.textPrimary)
          .textAlign(TextAlign.Center)
        Text(this.description)
          .fontSize(FontS.CAPTION)
          .fontColor(this.palette.textTertiary)
          .textAlign(TextAlign.Center)
          .lineHeight(20)
      }
      .alignItems(HorizontalAlign.Center)
      .padding({ left: Space.XXL, right: Space.XXL })

      if (this.actionText.length > 0) {
        Button(this.actionText, { type: ButtonType.Normal, stateEffect: true })
          .fontSize(FontS.BODY)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.palette.textInverse)
          .backgroundColor(this.palette.primary)
          .borderRadius(Radius.BUTTON)
          .height(44)
          .padding({ left: Space.XXL, right: Space.XXL })
          .onClick(() => {
            this.onAction();
          })
      }
    }
    .width('100%')
    .padding({ top: Space.XXXL, bottom: Space.XXXL })
    .alignItems(HorizontalAlign.Center)
    .justifyContent(FlexAlign.Center)
  }
}

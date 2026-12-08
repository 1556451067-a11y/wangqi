import { AppTheme, FontS, Palette, Space } from '../common/Theme';

/** 区块标题：主标题 + 可选副标题 + 可选右侧动作 */
@ComponentV2
export struct SectionHeader {
  @Param palette: Palette = AppTheme.dark();
  @Param title: string = '';
  @Param subtitle: string = '';
  @Param actionText: string = '';
  @Event onAction: () => void;

  build() {
    Row({ space: Space.S }) {
      Column({ space: Space.XS }) {
        Text(this.title)
          .fontSize(FontS.H3)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.palette.textPrimary)
        if (this.subtitle.length > 0) {
          Text(this.subtitle)
            .fontSize(FontS.MICRO)
            .fontColor(this.palette.textTertiary)
            .maxLines(2)
        }
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      if (this.actionText.length > 0) {
        Row({ space: Space.XS }) {
          Text(this.actionText)
            .fontSize(FontS.CAPTION)
            .fontColor(this.palette.primary)
          Image($r('app.media.ic_chevron'))
            .width(14)
            .height(14)
            .fillColor(this.palette.primary)
        }
        .height(44)
        .padding({ left: Space.S, right: Space.S })
        .onClick(() => {
          this.onAction();
        })
      }
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
  }
}

import { AppTheme, FontS, Palette, Radius, Space } from '../common/Theme';

/** 分段选择器（轻量 Segmented）：深色玻璃胶囊 + 选中高亮块 */
@ComponentV2
export struct Segmented {
  @Param palette: Palette = AppTheme.dark();
  @Param options: string[] = [];
  @Param selectedIndex: number = 0;
  @Event onSelect: (index: number) => void;

  build() {
    Row() {
      ForEach(this.options, (label: string, index: number) => {
        Text(label)
          .fontSize(FontS.CAPTION)
          .fontWeight(index === this.selectedIndex ? FontWeight.Medium : FontWeight.Regular)
          .fontColor(index === this.selectedIndex ? this.palette.textPrimary : this.palette.textSecondary)
          .textAlign(TextAlign.Center)
          .layoutWeight(1)
          .height(36)
          .borderRadius(Radius.CHIP)
          .backgroundColor(index === this.selectedIndex ? this.palette.surfaceStrong : Color.Transparent)
          .border({
            width: 1,
            color: index === this.selectedIndex ? this.palette.strokeStrong : Color.Transparent
          })
          .onClick(() => {
            this.onSelect(index);
          })
      }, (label: string, index: number) => label + '_' + index.toString() +
        (index === this.selectedIndex ? '_s' : '_n'))
    }
    .width('100%')
    .padding(Space.XS)
    .borderRadius(Radius.INPUT)
    .backgroundColor(this.palette.surface)
    .border({ width: 1, color: this.palette.stroke })
  }
}

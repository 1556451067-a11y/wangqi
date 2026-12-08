import { AppTheme, Palette, Radius, Space } from '../common/Theme';

/**
 * 玻璃拟态卡片容器：surface 底 + 1px stroke + 22 圆角 + 背景模糊。
 * 统一封装，保证全站卡片视觉一致（SPEC 2.1）。
 */
@ComponentV2
export struct GlassCard {
  @Param palette: Palette = AppTheme.dark();
  @Param contentPadding: number = Space.L;
  @Param radius: number = Radius.CARD;
  @Param tinted: boolean = false;
  @Param active: boolean = false;
  @Event onTap: () => void;
  @BuilderParam content: () => void;

  build() {
    Column() {
      this.content()
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding(this.contentPadding)
    .borderRadius(this.radius)
    .backgroundColor(this.tinted ? this.palette.surfaceStrong : this.palette.surface)
    .border({
      width: 1,
      color: this.active ? this.palette.primary : this.palette.stroke
    })
    .backdropBlur(20)
    .onClick(() => {
      this.onTap();
    })
  }
}

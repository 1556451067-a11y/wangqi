import { AppTheme, FontS, Palette, Radius, Space } from '../common/Theme';

/** 自绘玻璃底部导航：5 个 Tab，选中态为青色图标 + 浅底胶囊 + 指示点 */
@ComponentV2
export struct BottomNav {
  @Param palette: Palette = AppTheme.dark();
  @Param current: number = 0;
  @Event onSelect: (index: number) => void;

  private labels: string[] = ['控制台', '规则', '场景', '日志', '关于'];

  private iconAt(index: number): Resource {
    if (index === 1) {
      return $r('app.media.ic_nav_rules');
    }
    if (index === 2) {
      return $r('app.media.ic_nav_scenario');
    }
    if (index === 3) {
      return $r('app.media.ic_nav_logs');
    }
    if (index === 4) {
      return $r('app.media.ic_nav_about');
    }
    return $r('app.media.ic_nav_home');
  }

  build() {
    Row() {
      ForEach(this.labels, (label: string, index: number) => {
        Column({ space: Space.XS }) {
          Image(this.iconAt(index))
            .width(22)
            .height(22)
            .fillColor(index === this.current ? this.palette.primary : this.palette.textTertiary)
          Text(label)
            .fontSize(FontS.MICRO)
            .fontWeight(index === this.current ? FontWeight.Medium : FontWeight.Regular)
            .fontColor(index === this.current ? this.palette.primary : this.palette.textTertiary)
          Circle({ width: 4, height: 4 })
            .fill(index === this.current ? this.palette.primary : Color.Transparent)
        }
        .layoutWeight(1)
        .height(56)
        .justifyContent(FlexAlign.Center)
        .borderRadius(Radius.CHIP)
        .backgroundColor(index === this.current ? this.palette.surfaceActive : Color.Transparent)
        .onClick(() => {
          this.onSelect(index);
        })
      }, (label: string, index: number) => label + '_' + index.toString() +
        (index === this.current ? '_a' : '_n'))
    }
    .width('100%')
    .padding(Space.XS)
    .borderRadius(Radius.HERO)
    .backgroundColor(this.palette.surface)
    .border({ width: 1, color: this.palette.stroke })
    .backdropBlur(30)
    .shadow({ radius: 24, color: this.palette.shadow, offsetY: -4 })
  }
}

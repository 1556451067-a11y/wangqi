import { AppTheme, FontS, Palette, Radius, Space } from '../common/Theme';

/**
 * 状态胶囊：tone 决定语义色（primary/success/warning/danger/neutral），
 * 颜色全部从 Palette 派生，避免硬编码。
 */
@ComponentV2
export struct StatusPill {
  @Param palette: Palette = AppTheme.dark();
  @Param text: string = '';
  @Param tone: string = 'primary';
  @Param dot: boolean = false;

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
    if (this.tone === 'neutral') {
      return this.palette.textTertiary;
    }
    return this.palette.primary;
  }

  private toneBackground(): string {
    if (this.tone === 'success') {
      return this.palette.successSoft;
    }
    if (this.tone === 'warning') {
      return this.palette.warningSoft;
    }
    if (this.tone === 'danger') {
      return this.palette.dangerSoft;
    }
    if (this.tone === 'neutral') {
      return this.palette.surface;
    }
    return this.palette.primarySoft;
  }

  build() {
    Row({ space: Space.XS }) {
      if (this.dot) {
        Circle({ width: 6, height: 6 })
          .fill(this.toneColor())
      }
      Text(this.text)
        .fontSize(FontS.MICRO)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.toneColor())
    }
    .padding({ left: Space.S, right: Space.S, top: Space.XS, bottom: Space.XS })
    .backgroundColor(this.toneBackground())
    .borderRadius(Radius.PILL)
  }
}

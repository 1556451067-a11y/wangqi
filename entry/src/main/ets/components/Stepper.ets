import { AppTheme, FontS, Palette, Radius, Space } from '../common/Theme';

/** 数值步进器（ValueStepper 避免与 ArkUI 内置 Stepper 组件重名）：[-] 值 [+]；触控目标 40vp */
@ComponentV2
export struct ValueStepper {
  @Param palette: Palette = AppTheme.dark();
  @Param value: number = 1;
  @Param min: number = 1;
  @Param max: number = 10;
  @Param step: number = 1;
  @Param unit: string = '';
  @Event onChanged: (value: number) => void;

  private dec(): void {
    let v = this.value - this.step;
    if (v < this.min) {
      v = this.min;
    }
    if (v !== this.value) {
      this.onChanged(v);
    }
  }

  private inc(): void {
    let v = this.value + this.step;
    if (v > this.max) {
      v = this.max;
    }
    if (v !== this.value) {
      this.onChanged(v);
    }
  }

  build() {
    Row({ space: Space.S }) {
      Text('−')
        .fontSize(FontS.H3)
        .fontColor(this.value <= this.min ? this.palette.textTertiary : this.palette.textPrimary)
        .textAlign(TextAlign.Center)
        .width(40)
        .height(40)
        .borderRadius(Radius.PILL)
        .backgroundColor(this.palette.surfaceStrong)
        .onClick(() => {
          this.dec();
        })

      Text(this.value.toString() + this.unit)
        .fontSize(FontS.H3)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.palette.textPrimary)
        .textAlign(TextAlign.Center)
        .width(56)

      Text('+')
        .fontSize(FontS.H3)
        .fontColor(this.value >= this.max ? this.palette.textTertiary : this.palette.textPrimary)
        .textAlign(TextAlign.Center)
        .width(40)
        .height(40)
        .borderRadius(Radius.PILL)
        .backgroundColor(this.palette.surfaceStrong)
        .onClick(() => {
          this.inc();
        })
    }
    .alignItems(VerticalAlign.Center)
  }
}

import { AppTheme, FontS, Palette, Radius, Space } from '../common/Theme';
import { EnvSpec, MetricType } from '../model/Env';
import { iconByName } from './Icons';

/**
 * 环境指标滑杆：图标 + 名称 + 当前值 + 单位 + Slider。
 * 交互：拖动即回调（Store 内部 300ms 防抖持久化）；数值靠近规则阈值时文本/滑杆变为警示色。
 */
@ComponentV2
export struct EnvSlider {
  @Param palette: Palette = AppTheme.dark();
  @Param metric: MetricType = MetricType.TEMPERATURE;
  @Param value: number = 0;
  @Param thresholds: number[] = [];
  @Event onChanged: (value: number) => void;

  private nearThreshold(): boolean {
    const step: number = EnvSpec.step(this.metric);
    for (let i = 0; i < this.thresholds.length; i++) {
      if (Math.abs(this.value - this.thresholds[i]) <= step * 1.5) {
        return true;
      }
    }
    return false;
  }

  private accent(): string {
    return this.nearThreshold() ? this.palette.warning : this.palette.primary;
  }

  private accentSoft(): string {
    return this.nearThreshold() ? this.palette.warningSoft : this.palette.primarySoft;
  }

  private valueText(): string {
    if (this.metric === MetricType.TEMPERATURE) {
      return this.value.toFixed(1);
    }
    return Math.round(this.value).toString();
  }

  private rangeText(): string {
    return EnvSpec.min(this.metric).toString() + '–' + EnvSpec.max(this.metric).toString() +
      EnvSpec.unit(this.metric);
  }

  build() {
    Column({ space: Space.S }) {
      Row({ space: Space.M }) {
        Column() {
          Image(iconByName(EnvSpec.icon(this.metric)))
            .width(20)
            .height(20)
            .fillColor(this.accent())
        }
        .width(40)
        .height(40)
        .borderRadius(Radius.CHIP)
        .backgroundColor(this.accentSoft())
        .justifyContent(FlexAlign.Center)

        Column({ space: Space.XS }) {
          Text(EnvSpec.label(this.metric))
            .fontSize(FontS.MICRO)
            .fontColor(this.palette.textTertiary)
          Row({ space: Space.XS }) {
            Text(this.valueText())
              .fontSize(FontS.H3)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.accent())
            Text(EnvSpec.unit(this.metric))
              .fontSize(FontS.MICRO)
              .fontColor(this.palette.textTertiary)
          }
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Text(this.rangeText())
          .fontSize(FontS.MICRO)
          .fontColor(this.palette.textTertiary)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Slider({
        value: this.value,
        min: EnvSpec.min(this.metric),
        max: EnvSpec.max(this.metric),
        step: EnvSpec.step(this.metric),
        style: SliderStyle.OutSet
      })
        .width('100%')
        .trackThickness(6)
        .blockColor(this.palette.textPrimary)
        .selectedColor(this.accent())
        .trackColor(this.palette.track)
        .onChange((value: number, mode: SliderChangeMode) => {
          this.onChanged(value);
        })
    }
    .width('100%')
  }
}

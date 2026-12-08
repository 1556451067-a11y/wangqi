import { AppTheme, FontS, Palette, Radius, Space } from '../common/Theme';
import { Fmt } from '../common/Formatters';
import { DeviceProperty, DeviceState, DeviceType } from '../model/Device';
import { iconByName } from './Icons';

/**
 * 设备卡片（控制台 2 列网格）：
 * 开 = 青色光晕描边，关 = 灰化；开关 Toggle 带 0.92→1.0 回弹动画；
 * 点击卡片打开底部控制面板（DeviceSheet）。
 */
@ComponentV2
export struct DeviceCard {
  @Param palette: Palette = AppTheme.dark();
  @Param device: DeviceState = new DeviceState();
  @Local bounceScale: number = 1;
  @Local highlight: boolean = false;
  private lastUpdated: number = 0;
  @Event onOpen: () => void;
  @Event onTogglePower: (on: boolean) => void;
  @Event onSliderPercent: (value: number) => void;

  aboutToAppear(): void {
    this.lastUpdated = this.device.updatedAt;
  }

  /** 联动执行/手动控制导致设备状态被替换时，给卡片一次高亮脉冲反馈 */
  @Monitor('device')
  onDeviceUpdated(): void {
    if (this.device.updatedAt === this.lastUpdated) {
      return;
    }
    this.lastUpdated = this.device.updatedAt;
    animateTo({ duration: 160, curve: Curve.EaseOut }, () => {
      this.highlight = true;
    });
    setTimeout(() => {
      animateTo({ duration: 320, curve: Curve.EaseOut }, () => {
        this.highlight = false;
      });
    }, 180);
  }

  private cardScale(): number {
    return this.bounceScale * (this.highlight ? 1.02 : 1.0);
  }

  private hasPower(): boolean {
    return this.device.type !== DeviceType.CURTAIN;
  }

  private isActive(): boolean {
    if (this.device.type === DeviceType.CURTAIN) {
      return this.device.openPercent > 0;
    }
    return this.device.power;
  }

  private accent(): string {
    return this.isActive() ? this.palette.primary : this.palette.textTertiary;
  }

  private handleToggle(on: boolean): void {
    animateTo({ duration: 90, curve: Curve.EaseOut }, () => {
      this.bounceScale = 0.92;
    });
    setTimeout(() => {
      animateTo({ duration: 220, curve: Curve.EaseOut }, () => {
        this.bounceScale = 1;
      });
    }, 90);
    this.onTogglePower(on);
  }

  @Builder
  PowerFooter() {
    Row({ space: Space.S }) {
      Text('亮度')
        .fontSize(FontS.MICRO)
        .fontColor(this.palette.textTertiary)
      Stack({ alignContent: Alignment.Start }) {
        Text('')
          .width('100%')
          .height(4)
          .borderRadius(Radius.PILL)
          .backgroundColor(this.palette.track)
        Text('')
          .width(this.device.brightness.toString() + '%')
          .height(4)
          .borderRadius(Radius.PILL)
          .backgroundColor(this.accent())
      }
      .layoutWeight(1)
      .height(4)
      Text(Math.round(this.device.brightness).toString() + '%')
        .fontSize(FontS.MICRO)
        .fontColor(this.palette.textSecondary)
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  AcFooter() {
    Row({ space: Space.S }) {
      Text(Fmt.acModeLabel(this.device.acMode))
        .fontSize(FontS.MICRO)
        .fontColor(this.palette.textTertiary)
      Text('目标 ' + Fmt.propertyValueText(DeviceProperty.TARGET_TEMP,
        this.device.targetTemp.toString()))
        .fontSize(FontS.MICRO)
        .fontColor(this.accent())
        .layoutWeight(1)
      Image($r('app.media.ic_chevron'))
        .width(12)
        .height(12)
        .fillColor(this.palette.textTertiary)
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  CurtainFooter() {
    Column({ space: Space.S }) {
      Row({ space: Space.S }) {
        Text('开合度')
          .fontSize(FontS.MICRO)
          .fontColor(this.palette.textTertiary)
        Text(Math.round(this.device.openPercent).toString() + '%')
          .fontSize(FontS.MICRO)
          .fontColor(this.accent())
          .layoutWeight(1)
      }
      .width('100%')
      Slider({
        value: this.device.openPercent,
        min: 0,
        max: 100,
        step: 1,
        style: SliderStyle.OutSet
      })
        .width('100%')
        .trackThickness(4)
        .blockColor(this.palette.textPrimary)
        .selectedColor(this.palette.primary)
        .trackColor(this.palette.track)
        .onChange((value: number, mode: SliderChangeMode) => {
          this.onSliderPercent(value);
        })
    }
    .width('100%')
  }

  @Builder
  LevelFooter() {
    Row({ space: Space.XS }) {
      Text('档位')
        .fontSize(FontS.MICRO)
        .fontColor(this.palette.textTertiary)
        .layoutWeight(1)
      Text('')
        .width(Math.round(this.device.level) >= 1 ? 14 : 8)
        .height(4)
        .borderRadius(Radius.PILL)
        .backgroundColor(Math.round(this.device.level) >= 1 ? this.accent() : this.palette.track)
      Text('')
        .width(Math.round(this.device.level) >= 2 ? 14 : 8)
        .height(4)
        .borderRadius(Radius.PILL)
        .backgroundColor(Math.round(this.device.level) >= 2 ? this.accent() : this.palette.track)
      Text('')
        .width(Math.round(this.device.level) >= 3 ? 14 : 8)
        .height(4)
        .borderRadius(Radius.PILL)
        .backgroundColor(Math.round(this.device.level) >= 3 ? this.accent() : this.palette.track)
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
  }

  build() {
    Column({ space: Space.M }) {
      Row({ space: Space.XS }) {
        Column() {
          Image(iconByName(Fmt.typeIcon(this.device.type)))
            .width(20)
            .height(20)
            .fillColor(this.accent())
        }
        .width(34)
        .height(34)
        .borderRadius(Radius.CHIP)
        .backgroundColor(this.isActive() ? this.palette.primarySoft : this.palette.surfaceStrong)
        .justifyContent(FlexAlign.Center)

        Column({ space: 2 }) {
          Text(this.device.name)
            .fontSize(FontS.BODY)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.palette.textPrimary)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Text(Fmt.deviceSummary(this.device))
            .fontSize(FontS.MICRO)
            .fontColor(this.palette.textTertiary)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        if (this.hasPower()) {
          Toggle({ type: ToggleType.Switch, isOn: this.device.power })
            .selectedColor(this.palette.primary)
            .switchPointColor(this.palette.textInverse)
            .onChange((isOn: boolean) => {
              this.handleToggle(isOn);
            })
        }
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      if (this.device.type === DeviceType.LIGHT) {
        this.PowerFooter()
      } else if (this.device.type === DeviceType.AC) {
        this.AcFooter()
      } else if (this.device.type === DeviceType.CURTAIN) {
        this.CurtainFooter()
      } else {
        this.LevelFooter()
      }
    }
    .width('100%')
    .padding(Space.M)
    .borderRadius(Radius.CARD)
    .backgroundColor(this.isActive() ? this.palette.surfaceStrong : this.palette.surface)
    .border({ width: 1, color: this.isActive() ? this.palette.primary : this.palette.stroke })
    .shadow(this.isActive() || this.highlight ? {
      radius: this.highlight ? 26 : 18,
      color: this.palette.glow,
      offsetY: Space.S
    } : {
      radius: 0,
      color: Color.Transparent,
      offsetY: 0
    })
    .backdropBlur(20)
    .scale({ x: this.cardScale(), y: this.cardScale() })
    .opacity(this.isActive() ? 1 : 0.72)
    .onClick(() => {
      this.onOpen();
    })
  }
}

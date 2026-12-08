import { AppTheme, FontS, Palette, Radius, Space } from '../common/Theme';
import { Fmt } from '../common/Formatters';
import { AcMode, DeviceProperty, DeviceState, DeviceType } from '../model/Device';
import { iconByName } from './Icons';
import { Segmented } from './Segmented';
import { StatusPill } from './StatusPill';
import { ValueStepper } from './Stepper';

/**
 * 底部设备控制面板：开关、亮度/色温/目标温度/开合度滑杆、空调模式、档位。
 * 交互：任意属性改动立即通过 onSet 回写 Store（refreshDevice → 克隆替换 → 落库）。
 */
@ComponentV2
export struct DeviceSheet {
  @Param palette: Palette = AppTheme.dark();
  @Param device: DeviceState = new DeviceState();
  @Local powerOn: boolean = false;
  @Local brightnessValue: number = 0;
  @Local colorTemp: number = 4200;
  @Local targetTemp: number = 26;
  @Local openPercent: number = 0;
  @Local level: number = 1;
  @Local acMode: AcMode = AcMode.COOL;
  @Event onClose: () => void;
  @Event onSet: (property: DeviceProperty, value: string) => void;

  aboutToAppear(): void {
    this.powerOn = this.device.power;
    this.brightnessValue = this.device.brightness;
    this.colorTemp = this.device.colorTemp;
    this.targetTemp = this.device.targetTemp;
    this.openPercent = this.device.openPercent;
    this.level = this.device.level;
    this.acMode = this.device.acMode;
  }

  private hasPower(): boolean {
    return this.device.type !== DeviceType.CURTAIN;
  }

  private togglePower(on: boolean): void {
    this.powerOn = on;
    this.onSet(DeviceProperty.POWER, on ? 'true' : 'false');
  }

  private statusText(): string {
    if (this.device.type === DeviceType.CURTAIN) {
      return '开合 ' + Math.round(this.openPercent).toString() + '%';
    }
    return this.powerOn ? '运行中' : '已关闭';
  }

  private statusTone(): string {
    if (this.device.type === DeviceType.CURTAIN) {
      return 'primary';
    }
    return this.powerOn ? 'success' : 'neutral';
  }

  private modeLabels(): string[] {
    return ['制冷', '除湿', '送风', '自动'];
  }

  private modeIndex(): number {
    if (this.acMode === AcMode.DRY) {
      return 1;
    }
    if (this.acMode === AcMode.FAN) {
      return 2;
    }
    if (this.acMode === AcMode.AUTO) {
      return 3;
    }
    return 0;
  }

  private setMode(index: number): void {
    let mode: AcMode = AcMode.COOL;
    if (index === 1) {
      mode = AcMode.DRY;
    } else if (index === 2) {
      mode = AcMode.FAN;
    } else if (index === 3) {
      mode = AcMode.AUTO;
    }
    this.acMode = mode;
    this.onSet(DeviceProperty.AC_MODE, mode);
  }


  @Builder
  BrightnessControl() {
    Column({ space: Space.S }) {
      Row({ space: Space.S }) {
        Text('亮度')
          .fontSize(FontS.CAPTION)
          .fontColor(this.palette.textSecondary)
        Text(Math.round(this.brightnessValue).toString() + '%')
          .fontSize(FontS.CAPTION)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.palette.primary)
          .layoutWeight(1)
          .textAlign(TextAlign.End)
      }
      .width('100%')
      Slider({ value: this.brightnessValue, min: 0, max: 100, step: 1, style: SliderStyle.OutSet })
        .width('100%')
        .trackThickness(6)
        .blockColor(this.palette.textPrimary)
        .selectedColor(this.palette.primary)
        .trackColor(this.palette.track)
        .onChange((value: number, mode: SliderChangeMode) => {
          this.brightnessValue = value;
          this.onSet(DeviceProperty.BRIGHTNESS, Math.round(value).toString());
        })
    }
    .width('100%')
  }

  @Builder
  ColorTempControl() {
    Column({ space: Space.S }) {
      Row({ space: Space.S }) {
        Text('色温')
          .fontSize(FontS.CAPTION)
          .fontColor(this.palette.textSecondary)
        Text(Math.round(this.colorTemp).toString() + 'K')
          .fontSize(FontS.CAPTION)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.palette.primary)
          .layoutWeight(1)
          .textAlign(TextAlign.End)
      }
      .width('100%')
      Slider({ value: this.colorTemp, min: 2700, max: 6500, step: 100, style: SliderStyle.OutSet })
        .width('100%')
        .trackThickness(6)
        .blockColor(this.palette.textPrimary)
        .selectedColor(this.palette.secondary)
        .trackColor(this.palette.track)
        .onChange((value: number, mode: SliderChangeMode) => {
          this.colorTemp = value;
          this.onSet(DeviceProperty.COLOR_TEMP, Math.round(value).toString());
        })
    }
    .width('100%')
  }

  @Builder
  TargetTempControl() {
    Column({ space: Space.S }) {
      Row({ space: Space.S }) {
        Text('目标温度')
          .fontSize(FontS.CAPTION)
          .fontColor(this.palette.textSecondary)
        Text(this.targetTemp.toFixed(1) + '℃')
          .fontSize(FontS.CAPTION)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.palette.primary)
          .layoutWeight(1)
          .textAlign(TextAlign.End)
      }
      .width('100%')
      Slider({ value: this.targetTemp, min: 16, max: 30, step: 0.5, style: SliderStyle.OutSet })
        .width('100%')
        .trackThickness(6)
        .blockColor(this.palette.textPrimary)
        .selectedColor(this.palette.primary)
        .trackColor(this.palette.track)
        .onChange((value: number, mode: SliderChangeMode) => {
          this.targetTemp = value;
          this.onSet(DeviceProperty.TARGET_TEMP, value.toFixed(1));
        })
    }
    .width('100%')
  }

  @Builder
  OpenPercentControl() {
    Column({ space: Space.S }) {
      Row({ space: Space.S }) {
        Text('开合度')
          .fontSize(FontS.CAPTION)
          .fontColor(this.palette.textSecondary)
        Text(Math.round(this.openPercent).toString() + '%')
          .fontSize(FontS.CAPTION)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.palette.primary)
          .layoutWeight(1)
          .textAlign(TextAlign.End)
      }
      .width('100%')
      Slider({ value: this.openPercent, min: 0, max: 100, step: 1, style: SliderStyle.OutSet })
        .width('100%')
        .trackThickness(6)
        .blockColor(this.palette.textPrimary)
        .selectedColor(this.palette.primary)
        .trackColor(this.palette.track)
        .onChange((value: number, mode: SliderChangeMode) => {
          this.openPercent = value;
          this.onSet(DeviceProperty.OPEN_PERCENT, Math.round(value).toString());
        })
    }
    .width('100%')
  }

  @Builder
  ModeControl() {
    Column({ space: Space.S }) {
      Text('运行模式')
        .fontSize(FontS.CAPTION)
        .fontColor(this.palette.textSecondary)
        .width('100%')
      Segmented({
        palette: this.palette,
        options: this.modeLabels(),
        selectedIndex: this.modeIndex(),
        onSelect: (index: number) => {
          this.setMode(index);
        }
      })
    }
    .width('100%')
  }

  @Builder
  LevelControl() {
    Row({ space: Space.S }) {
      Column({ space: Space.XS }) {
        Text('档位')
          .fontSize(FontS.CAPTION)
          .fontColor(this.palette.textSecondary)
        Text('1 档最安静，3 档最强')
          .fontSize(FontS.MICRO)
          .fontColor(this.palette.textTertiary)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      ValueStepper({
        palette: this.palette,
        value: this.level,
        min: 1,
        max: 3,
        step: 1,
        unit: ' 档',
        onChanged: (value: number) => {
          this.level = value;
          this.onSet(DeviceProperty.LEVEL, Math.round(value).toString());
        }
      })
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      Text('')
        .width('100%')
        .height('100%')
        .backgroundColor(this.palette.shadow)
        .onClick(() => {
          this.onClose();
        })

      Column({ space: Space.L }) {
        Text('')
          .width(36)
          .height(4)
          .borderRadius(Radius.PILL)
          .backgroundColor(this.palette.track)

        Row({ space: Space.M }) {
          Column() {
            Image(iconByName(Fmt.typeIcon(this.device.type)))
              .width(24)
              .height(24)
              .fillColor(this.palette.primary)
          }
          .width(44)
          .height(44)
          .borderRadius(Radius.CHIP)
          .backgroundColor(this.palette.primarySoft)
          .justifyContent(FlexAlign.Center)

          Column({ space: Space.XS }) {
            Text(this.device.name)
              .fontSize(FontS.H3)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.palette.textPrimary)
            StatusPill({
              palette: this.palette,
              text: this.statusText(),
              tone: this.statusTone(),
              dot: true
            })
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          Column() {
            Image($r('app.media.ic_close'))
              .width(18)
              .height(18)
              .fillColor(this.palette.textSecondary)
          }
          .width(40)
          .height(40)
          .borderRadius(Radius.PILL)
          .backgroundColor(this.palette.surfaceStrong)
          .justifyContent(FlexAlign.Center)
          .onClick(() => {
            this.onClose();
          })
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        if (this.hasPower()) {
          Row({ space: Space.S }) {
            Column({ space: Space.XS }) {
              Text('电源')
                .fontSize(FontS.CAPTION)
                .fontColor(this.palette.textSecondary)
              Text(this.powerOn ? '设备已开启' : '设备已关闭')
                .fontSize(FontS.MICRO)
                .fontColor(this.palette.textTertiary)
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)

            Toggle({ type: ToggleType.Switch, isOn: this.powerOn })
              .selectedColor(this.palette.primary)
              .switchPointColor(this.palette.textInverse)
              .onChange((isOn: boolean) => {
                this.togglePower(isOn);
              })
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)
        }

        if (this.device.type === DeviceType.LIGHT) {
          this.BrightnessControl()
          this.ColorTempControl()
        } else if (this.device.type === DeviceType.AC) {
          this.TargetTempControl()
          this.ModeControl()
        } else if (this.device.type === DeviceType.CURTAIN) {
          this.OpenPercentControl()
        } else {
          this.LevelControl()
        }

        Text(Fmt.deviceSummary(this.device))
          .fontSize(FontS.MICRO)
          .fontColor(this.palette.textTertiary)
          .width('100%')
          .textAlign(TextAlign.Center)
      }
      .width('100%')
      .constraintSize({ maxHeight: '86%' })
      .padding({ left: Space.PAGE, right: Space.PAGE, top: Space.M, bottom: Space.XXL })
      .borderRadius({ topLeft: Radius.HERO, topRight: Radius.HERO })
      .backgroundColor(this.palette.bgElevated)
      .border({ width: 1, color: this.palette.stroke })
      .shadow({ radius: 30, color: this.palette.shadow, offsetY: -6 })
      .transition(TransitionEffect.translate({ y: 260 }))
    }
    .width('100%')
    .height('100%')
    .transition(TransitionEffect.OPACITY)
  }
}

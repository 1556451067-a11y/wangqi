import { common } from '@kit.AbilityKit';
import { preferences, relationalStore } from '@kit.ArkData';
import { AppTheme, FontS, Palette, Radius, Space } from '../common/Theme';

@ObservedV2
class SmokeStore {
  @Trace count: number = 0;
  @Trace dbMsg: string = '数据库检测中…';
  @Trace prefsMsg: string = '偏好检测中…';
}

@Entry
@ComponentV2
struct Index {
  @Local store: SmokeStore = new SmokeStore();
  @Local theme: Palette = AppTheme.dark();
  private canvasCtx: CanvasRenderingContext2D =
    new CanvasRenderingContext2D(new RenderingContextSettings(true));

  aboutToAppear(): void {
    const ctx = getContext(this) as common.UIAbilityContext;
    relationalStore.getRdbStore(ctx, {
      name: 'smoke.db',
      securityLevel: relationalStore.SecurityLevel.S1
    }).then((store: relationalStore.RdbStore) => {
      this.store.dbMsg = 'RDB 正常 · version=' + store.version;
    }).catch((err: Error) => {
      this.store.dbMsg = 'RDB 异常 · ' + err.message;
    });
    preferences.getPreferences(ctx, 'qiju_prefs').then(() => {
      this.store.prefsMsg = 'Preferences 正常';
    }).catch((err: Error) => {
      this.store.prefsMsg = 'Preferences 异常 · ' + err.message;
    });
  }

  private drawRing(): void {
    const w = this.canvasCtx.width;
    const h = this.canvasCtx.height;
    const cx = w / 2;
    const cy = h / 2;
    const r = Math.min(w, h) / 2 - 8;
    this.canvasCtx.clearRect(0, 0, w, h);
    this.canvasCtx.lineWidth = 10;
    this.canvasCtx.lineCap = 'round';
    this.canvasCtx.strokeStyle = 'rgba(255,255,255,0.12)';
    this.canvasCtx.beginPath();
    this.canvasCtx.arc(cx, cy, r, 0, Math.PI * 2);
    this.canvasCtx.stroke();
    this.canvasCtx.strokeStyle = this.theme.primary;
    this.canvasCtx.beginPath();
    this.canvasCtx.arc(cx, cy, r, -Math.PI / 2, -Math.PI / 2 + Math.PI * 1.5);
    this.canvasCtx.stroke();
  }

  build() {
    Column({ space: Space.L }) {
      Row({ space: Space.S }) {
        Image($r('app.media.ic_light')).width(40).height(40).fillColor(this.theme.primary)
        Text('栖居 QIJU').fontSize(FontS.H1).fontColor(this.theme.textPrimary).fontWeight(700)
      }
      .width('100%')

      Text('智能宿舍联动实验室 · 冒烟测试').fontSize(FontS.BODY).fontColor(this.theme.textSecondary)

      Row({ space: Space.L }) {
        Canvas(this.canvasCtx).width(120).height(120).onReady(() => {
          this.drawRing();
        })
        Column({ space: Space.XS }) {
          Text(this.store.dbMsg).fontSize(FontS.CAPTION).fontColor(this.theme.primary)
          Text(this.store.prefsMsg).fontSize(FontS.CAPTION).fontColor(this.theme.secondary)
          Text('计数：' + this.store.count).fontSize(FontS.BODY).fontColor(this.theme.textPrimary)
        }
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')

      Row({ space: Space.M }) {
        Image($r('app.media.ic_nav_rules')).width(28).height(28).fillColor(this.theme.textPrimary)
        Image($r('app.media.ic_ac')).width(28).height(28).fillColor(this.theme.secondary)
        Image($r('app.media.ic_spark')).width(28).height(28).fillColor(this.theme.warning)
      }
      .padding(Space.L)
      .borderRadius(Radius.CARD)
      .backgroundColor(this.theme.surface)
      .border({ width: 1, color: this.theme.stroke })

      Button('点击 +1').onClick(() => {
        this.store.count += 1;
      })
    }
    .width('100%')
    .height('100%')
    .padding(Space.PAGE)
    .linearGradient({
      angle: 160,
      colors: [[this.theme.bgTop, 0.0], [this.theme.bgBottom, 1.0]]
    })
  }
}

import { AppTheme, FontS, Motion, Palette, Space } from '../common/Theme';

/**
 * 环境舒适度 Canvas 环。
 * 动效：0 → score 的弧线增长 700ms（用 setInterval 分帧重绘 + 三次方缓出，
 * 因为 Canvas 不会随状态自动重绘，必须在定时器里显式 drawRing）。
 */
@ComponentV2
export struct MetricRing {
  @Param palette: Palette = AppTheme.dark();
  @Param score: number = 0;
  @Param levelText: string = '';
  @Param levelColor: string = AppTheme.dark().primary;
  @Param ringSize: number = 132;
  @Param thickness: number = 10;
  @Local displayScore: number = 0;

  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);
  private ringProgress: number = 0;
  private timerId: number = -1;
  private canvasReady: boolean = false;

  aboutToAppear(): void {
    this.startAnimation();
  }

  aboutToDisappear(): void {
    this.stopTimer();
  }

  @Monitor('score')
  onScoreChanged(): void {
    this.startAnimation();
  }

  @Monitor('palette')
  onPaletteChanged(): void {
    this.drawRing();
  }

  @Monitor('levelColor')
  onLevelColorChanged(): void {
    this.drawRing();
  }

  private stopTimer(): void {
    if (this.timerId >= 0) {
      clearInterval(this.timerId);
      this.timerId = -1;
    }
  }

  private startAnimation(): void {
    this.stopTimer();
    const target: number = Math.max(0, Math.min(100, this.score));
    const totalFrames: number = Math.max(12, Math.round(Motion.SLOW / 16));
    let frame: number = 0;
    this.timerId = setInterval(() => {
      frame++;
      const t: number = Math.min(1, frame / totalFrames);
      const eased: number = 1 - Math.pow(1 - t, 3);
      this.ringProgress = eased;
      this.displayScore = target * eased;
      this.drawRing();
      if (t >= 1) {
        this.stopTimer();
      }
    }, 16);
  }

  private drawRing(): void {
    if (!this.canvasReady) {
      return;
    }
    const w: number = this.ctx.width;
    const h: number = this.ctx.height;
    if (w <= 0 || h <= 0) {
      return;
    }
    const cx: number = w / 2;
    const cy: number = h / 2;
    const radius: number = Math.min(w, h) / 2 - this.thickness;
    this.ctx.clearRect(0, 0, w, h);
    this.ctx.lineWidth = this.thickness;
    this.ctx.lineCap = 'round';
    // 底环
    this.ctx.strokeStyle = this.palette.track;
    this.ctx.shadowBlur = 0;
    this.ctx.beginPath();
    this.ctx.arc(cx, cy, radius, 0, Math.PI * 2);
    this.ctx.stroke();
    // 进度环：从 12 点方向顺时针增长，末端带光晕
    if (this.ringProgress > 0.001) {
      const end: number = -Math.PI / 2 + Math.PI * 2 * this.ringProgress;
      this.ctx.strokeStyle = this.levelColor;
      this.ctx.shadowColor = this.levelColor;
      this.ctx.shadowBlur = 14;
      this.ctx.beginPath();
      this.ctx.arc(cx, cy, radius, -Math.PI / 2, end);
      this.ctx.stroke();
      this.ctx.shadowBlur = 0;
    }
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      Canvas(this.ctx)
        .width(this.ringSize)
        .height(this.ringSize)
        .onReady(() => {
          this.canvasReady = true;
          this.drawRing();
        })
      Column({ space: Space.XS }) {
        Text(this.displayScore.toFixed(0))
          .fontSize(FontS.DISPLAY)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.palette.textPrimary)
        Text(this.levelText)
          .fontSize(FontS.CAPTION)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.levelColor)
      }
      .alignItems(HorizontalAlign.Center)
      .justifyContent(FlexAlign.Center)
    }
    .width(this.ringSize)
    .height(this.ringSize)
  }
}

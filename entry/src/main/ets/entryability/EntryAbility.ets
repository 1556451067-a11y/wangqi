import { AbilityConstant, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';

const DOMAIN = 0x0000;

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    hilog.info(DOMAIN, 'qiju', '%{public}s', 'Ability onCreate');
    try {
      this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_DARK);
    } catch (err) {
      hilog.error(DOMAIN, 'qiju', 'Failed to set colorMode. Cause: %{public}s', JSON.stringify(err));
    }
  }

  private applySystemBar(windowStage: window.WindowStage): void {
    try {
      const mainWindow: window.Window = windowStage.getMainWindowSync();
      mainWindow.setWindowBackgroundColor('#050A13');
      mainWindow.setWindowSystemBarProperties({
        statusBarColor: '#050A13',
        statusBarContentColor: '#FFFFFF',
        navigationBarColor: '#050A13',
        navigationBarContentColor: '#FFFFFF'
      }).then(() => {
        hilog.info(DOMAIN, 'qiju', 'system bar properties applied');
      }).catch((err: BusinessError) => {
        hilog.error(DOMAIN, 'qiju', 'system bar properties failed: %{public}s', err.message);
      });
    } catch (err) {
      hilog.error(DOMAIN, 'qiju', 'Failed to set window style. Cause: %{public}s', JSON.stringify(err));
    }
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    hilog.info(DOMAIN, 'qiju', '%{public}s', 'Ability onWindowStageCreate');
    this.applySystemBar(windowStage);

    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(DOMAIN, 'qiju', 'Failed to load the content. Cause: %{public}s', JSON.stringify(err));
        return;
      }
      hilog.info(DOMAIN, 'qiju', 'Succeeded in loading the content.');
      // 内容加载完成后再次应用，覆盖系统默认浅色系统栏
      this.applySystemBar(windowStage);
      setTimeout(() => {
        this.applySystemBar(windowStage);
      }, 600);
    });
  }

  onWindowStageDestroy(): void {
    hilog.info(DOMAIN, 'qiju', '%{public}s', 'Ability onWindowStageDestroy');
  }

  onForeground(): void {
    hilog.info(DOMAIN, 'qiju', '%{public}s', 'Ability onForeground');
  }

  onBackground(): void {
    hilog.info(DOMAIN, 'qiju', '%{public}s', 'Ability onBackground');
  }
}

import { AbilityConstant, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
import { AppConfig } from '../common/AppConfig'
import { CacheService } from '../service/CacheService'
import { DatabaseService } from '../service/DatabaseService'
import { MediaSessionService } from '../service/MediaSessionService'
import { AudioService } from '../service/AudioService'

const DOMAIN = 0x0000;

export default class LiyangAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    try{
      AppConfig.init()
      hilog.info(DOMAIN, 'LiYang', 'success to init config of app');
    } catch (err) {
      hilog.error(DOMAIN, 'LiYang', 'Failed to init config: %{public}s', (err as Error).message);
    }
    // 初始化缓存目录与本地数据库（异步, 不阻塞 UI 加载）
    this.initAsyncResources(this.context)
    // 初始化 AVSession 后台播放
    MediaSessionService.create(this.context).catch((err: Error) => {
      hilog.warn(DOMAIN, 'LiYang', 'MediaSession create failed: %{public}s', err.message)
    })
    AudioService.initMediaSession()
    try {
      this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET);
    } catch (err) {
      hilog.error(DOMAIN, 'testTag', 'Failed to set colorMode. Cause: %{public}s', (err as Error).message);
    }
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onCreate');
  }

  /**
   * 异步初始化缓存与本地数据库
   * - CacheService 必须先于 AudioCacheService / ImageCacheService 等使用方调用
   * - DatabaseService 同步歌单/收藏/历史本地副本
   */
  private async initAsyncResources(ctx: Context): Promise<void> {
    try {
      await CacheService.init(ctx)
      hilog.info(DOMAIN, 'LiYang', 'CacheService initialized')
    } catch (err) {
      hilog.error(DOMAIN, 'LiYang', 'CacheService init failed: %{public}s', (err as Error).message)
    }
    try {
      await DatabaseService.init(ctx)
      hilog.info(DOMAIN, 'LiYang', 'DatabaseService initialized')
    } catch (err) {
      hilog.error(DOMAIN, 'LiYang', 'DatabaseService init failed: %{public}s', (err as Error).message)
    }
  }

  onDestroy(): void {
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onDestroy');
    void MediaSessionService.destroy()
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    // Main window is created, set main page for this ability
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onWindowStageCreate');

    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(DOMAIN, 'testTag', 'Failed to load the content. Cause: %{public}s', (err as Error).message);
        return;
      }
      hilog.info(DOMAIN, 'testTag', 'Succeeded in loading the content.');
    });
  }

  onWindowStageDestroy(): void {
    // Main window is destroyed, release UI related resources
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onWindowStageDestroy');
  }

  onForeground(): void {
    // Ability has brought to foreground
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onForeground');
  }

  onBackground(): void {
    // Ability has back to background
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onBackground');
  }
}
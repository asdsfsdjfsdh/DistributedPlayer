import { bundleManager } from '@kit.AbilityKit'
import { hilog } from '@kit.PerformanceAnalysisKit'

const DOMAIN = 0x0005
const TAG = 'AppConfig'

/**
 * 应用配置数据结构（与 resources/base/profile/app_config.json 对应）
 */
interface AppConfigData {
  apiBaseUrl: string
  connectTimeout: number
  readTimeout: number
}

/**
 * 应用全局配置 — 通过 bundleManager 同步读取 $profile:app_config
 * 
 * 在 LiyangAbility.onCreate() 中调用 AppConfig.init() 初始化后，
 * 业务代码可通过静态 getter 同步访问所有配置项
 */
export class AppConfig {
  private static _config: AppConfigData | null = null

  /**
   * 初始化配置，必须在 Ability.onCreate() 中最早调用
   */
  static init(): void {
    try {
      const profiles = bundleManager.getProfileByAbilitySync('liyang', 'LiyangAbility', 'app_config')
      if (profiles.length > 0) {
        AppConfig._config = JSON.parse(profiles[0]) as AppConfigData
      }
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'AppConfig初始化失败: %{public}s', JSON.stringify(err))
    }
  }

  /** 后端 API 基础地址 */
  static get apiBaseUrl(): string {
    return AppConfig._config?.apiBaseUrl ?? ''
  }

  /** 网络请求连接超时（毫秒） */
  static get connectTimeout(): number {
    return AppConfig._config?.connectTimeout ?? 10000
  }

  /** 网络请求读取超时（毫秒） */
  static get readTimeout(): number {
    return AppConfig._config?.readTimeout ?? 10000
  }
}

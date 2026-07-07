import { bundleManager } from '@kit.AbilityKit'
import { hilog } from '@kit.PerformanceAnalysisKit'

const DOMAIN = 0x0005
const TAG = 'AppConfig'

/**
 * 缓存配置（与 app_config.json 的 cache 子对象对应）
 */
interface CacheConfig {
  /** 单个 Range 下载块大小（KB） */
  audioChunkKB: number
  /** 音频下载并发块数 */
  audioConcurrentChunks: number
  /** 音频下载连接超时（毫秒） */
  audioConnectTimeout: number
  /** 封面图片最大尺寸（KB），超过则不落盘 */
  coverMaxSizeKB: number
}

/**
 * 应用配置数据结构（与 resources/base/profile/app_config.json 对应）
 */
interface AppConfigData {
  apiBaseUrl: string
  connectTimeout: number
  readTimeout: number
  cache?: CacheConfig
}

/** 缓存配置默认值（在 profile 缺失时兜底, 调用方不感知） */
const DEFAULT_CACHE_CONFIG: CacheConfig = {
  audioChunkKB: 256,
  audioConcurrentChunks: 2,
  audioConnectTimeout: 30000,
  coverMaxSizeKB: 500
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
      hilog.info(DOMAIN, TAG, '读取到 %{public}d 个profile文件', profiles.length)
      if (profiles.length > 0) {
        AppConfig._config = JSON.parse(profiles[0]) as AppConfigData
        hilog.info(DOMAIN, TAG, 'AppConfig加载成功, apiBaseUrl=%{public}s', AppConfig._config.apiBaseUrl)
      } else {
        hilog.warn(DOMAIN, TAG, '未找到app_config profile，使用默认配置')
      }
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'AppConfig初始化失败: %{public}s', (err as Error).message)
    }
  }

  /** 后端 API 基础地址 */
  static get apiBaseUrl(): string {
    return AppConfig._config?.apiBaseUrl ?? 'http://10.118.193.84:8088'
  }

  /** 网络请求连接超时（毫秒） */
  static get connectTimeout(): number {
    return AppConfig._config?.connectTimeout ?? 10000
  }

  /** 网络请求读取超时（毫秒） */
  static get readTimeout(): number {
    return AppConfig._config?.readTimeout ?? 10000
  }

  /**
   * 缓存配置（只读视图）
   * - profile 缺失或字段不全时, 由 DEFAULT_CACHE_CONFIG 兜底各字段
   * - 调用方应通过此单一入口访问, 不得散落默认参数
   */
  static get cache(): Readonly<CacheConfig> {
    const user = AppConfig._config?.cache
    if (user === undefined) {
      return DEFAULT_CACHE_CONFIG
    }
    return {
      audioChunkKB: user.audioChunkKB ?? DEFAULT_CACHE_CONFIG.audioChunkKB,
      audioConcurrentChunks: user.audioConcurrentChunks ?? DEFAULT_CACHE_CONFIG.audioConcurrentChunks,
      audioConnectTimeout: user.audioConnectTimeout ?? DEFAULT_CACHE_CONFIG.audioConnectTimeout,
      coverMaxSizeKB: user.coverMaxSizeKB ?? DEFAULT_CACHE_CONFIG.coverMaxSizeKB
    }
  }
}
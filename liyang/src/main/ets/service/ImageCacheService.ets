/**
 * ImageCacheService — 封面图片磁盘缓存服务
 *
 * 协作:
 *   - 调用方 1: components/CachedImage.ets —— UI 占位/失败回退入口
 *   - 调用方 2: service/CacheService.ets   —— 提供 coversDir 路径决策
 *
 * 设计要点:
 *   - 命中: 直接返回 CacheService 计算的本地路径, 零网络
 *   - 未命中: http.createHttp() + ARRAY_BUFFER 下载, 写入 covers/{hash}.jpg
 *   - 失败: 抛出 Error 由调用方决定回退, 本服务不缓存失败结果
 *   - 超时 30s, 单文件大小不超过 AppConfig.cache.coverMaxSizeKB
 *   - 每次请求都立即 destroy http 句柄, 杜绝泄漏
 *
 * 服务边界:
 *   - 不接触 UI 状态, 不持有任何 @State
 *   - 不可重入并发: 同一 URL 多次并发调用时, 调用方应自行去重 (本期搜索/歌单/单首播放场景无并发风险)
 */
import { http } from '@kit.NetworkKit'
import { BusinessError } from '@kit.BasicServicesKit'
import { fileIo } from '@kit.CoreFileKit'
import { buffer } from '@kit.ArkTS'
import { hilog } from '@kit.PerformanceAnalysisKit'
import { AppConfig } from '../common/AppConfig'
import { CacheService } from './CacheService'

const DOMAIN = 0x0007
const TAG = 'ImageCacheService'

export class ImageCacheService {
  private constructor() {}

  /**
   * 加载封面图片, 优先命中本地缓存, 未命中则网络下载并落盘
   * @param url 完整 HTTP 封面 URL
   * @returns 本地绝对路径 (命中或下载完成)
   * @throws 网络失败或文件超过 coverMaxSizeKB 时抛 Error
   */
  static async load(url: string): Promise<string> {
    if (url.length === 0) {
      return ''
    }
    // 1. 命中本地缓存
    const cachedPath = await CacheService.getCoverPath(url)
    if (cachedPath.length > 0) {
      hilog.info(DOMAIN, TAG, 'hit cache: %{public}s', url.substring(0, 64))
      return cachedPath
    }

    // 2. 网络下载 (字节流)
    const writePath = await CacheService.getCoverWritePath(url)
    let httpRequest: http.HttpRequest | null = null
    try {
      httpRequest = http.createHttp()
      const response = await httpRequest.request(url, {
        method: http.RequestMethod.GET,
        expectDataType: http.HttpDataType.ARRAY_BUFFER,
        connectTimeout: 30000,
        readTimeout: 30000
      })
      if (response.responseCode !== 200) {
        throw new Error(`HTTP ${response.responseCode}`)
      }
      const arrayBuffer = response.result as ArrayBuffer
      // 3. 大小校验
      const sizeKB = arrayBuffer.byteLength / 1024
      if (sizeKB > AppConfig.cache.coverMaxSizeKB) {
        hilog.warn(DOMAIN, TAG, '封面超过 %{public}d KB 限制 (%{public}d KB), 拒绝缓存: %{public}s',
          AppConfig.cache.coverMaxSizeKB, Math.ceil(sizeKB), url.substring(0, 64))
        // 仍返回 buffer 给本次显示? 此处抛错由 CachedImage 回退占位, 保持简单
        throw new Error(`image too large: ${Math.ceil(sizeKB)} KB`)
      }
      // 4. 写入本地文件 (TRUNC 防止旧文件残留)
      const file = fileIo.openSync(writePath,
        fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC)
      fileIo.writeSync(file.fd, arrayBuffer)
      fileIo.closeSync(file)
      hilog.info(DOMAIN, TAG, 'downloaded cover to %{public}s (%{public}d bytes)',
        writePath, arrayBuffer.byteLength)
      return writePath
    } catch (err) {
      const e = err as BusinessError
      hilog.warn(DOMAIN, TAG, 'download cover failed, url=%{public}s, code=%{public}d, msg=%{public}s',
        url.substring(0, 64), e.code, e.message)
      throw new Error(`cover download failed: ${e.message}`)
    } finally {
      if (httpRequest !== null) {
        httpRequest.destroy()
      }
    }
  }

  /**
   * 同步检查本地是否已缓存 (无 I/O 网络等待); 用于 Avatar 首屏决定是否走网络
   * @returns 命中本地路径, 否则 ''
   */
  static async isCached(url: string): Promise<string> {
    return CacheService.getCoverPath(url)
  }

  /**
   * 工具方法: 用于调试 — 删除单张封面
   */
  static async evict(url: string): Promise<void> {
    const path = await CacheService.getCoverPath(url)
    if (path.length === 0) {
      return
    }
    try {
      fileIo.unlinkSync(path)
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'evict failed: %{public}s', (err as Error).message)
    }
  }
}
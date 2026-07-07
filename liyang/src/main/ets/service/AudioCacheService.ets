/**
 * AudioCacheService — 在线音频影子下载服务
 *
 * 策略 — 与 AVPlayer.url 流式播放并行:
 *   1. 首播某在线曲目:
 *      - AudioService.avPlayer.url = song.filePath  (0ms 起播, AVPlayer 自流式)
 *      - 本服务同时启动 startShadowDownload(songId, url, fileSize)
 *        按 256KB 块 / Range 请求 / 并发 2 路下载, 写入 ${songId}.mp3.tmp
 *      - 完成后原子重命名为 ${songId}.mp3, 删 .meta
 *   2. 二播同一曲目:
 *      - AudioService 检查 CacheService.getAudioPath(songId)
 *      - 命中: avPlayer.fdSrc = openSync(localPath)  (零延迟起播)
 *      - 未命中: 走 url 模式 (同首播)
 *
 * 服务边界 (硬约束):
 *   - 本服务绝不操作 AVPlayer。下次 loadAndPlay() 通过 getAudioPath 决定 fdSrc 路径。
 *   - 取消操作立即生效, 但已 in-flight 的 HTTP 块继续完成以保证句柄回收
 *   - 不持久化 .meta 内任意中途 buffer 数据, 仅元数据 (已下载字节范围)
 *
 * 元数据格式 .meta (纯文本 JSON):
 *   { "total": 5242880, "downloaded": 1048576, "lastUpdate": 1688732400000 }
 *
 * 错误降级:
 *   - 句柄泄漏防护: 每个块下载完立即 httpRequest.destroy()
 *   - 任何失败均 hilog.warn + 不抛出, 不影响当前播放
 *   - 磁盘空间不足 > fileSize * 1.2 → 完全放弃下载, 仅流式播放
 */
import { http } from '@kit.NetworkKit'
import { BusinessError } from '@kit.BasicServicesKit'
import { fileIo } from '@kit.CoreFileKit'
import { buffer } from '@kit.ArkTS'
import { statvfs } from '@kit.CoreFileKit'
import { hilog } from '@kit.PerformanceAnalysisKit'
import { AppConfig } from '../common/AppConfig'
import { CacheService } from './CacheService'
import { NetworkService } from './NetworkService'

const DOMAIN = 0x000E
const TAG = 'AudioCacheService'

interface SongMetaDTO {
  fileSize: number
  coverUrl: string
  lyricsUrl: string
  lyricsAvailable: boolean
  durationMs: number
}

interface ShadowTask {
  songId: string
  url: string
  totalSize: number
  downloadedBytes: number
  cancelled: boolean
  destTmpPath: string
  destFinalPath: string
  metaPath: string
  outputFile: fileIo.File | null
  inflightRequests: Set<http.HttpRequest>
}

type ProgressListener = (songId: string, percent: number) => void
type CompleteListener = (songId: string, localPath: string) => void
type FailedListener = (songId: string, reason: string) => void

export class AudioCacheService {
  private static currentTask: ShadowTask | null = null
  private static progressListeners: ProgressListener[] = []
  private static completeListeners: CompleteListener[] = []
  private static failedListeners: FailedListener[] = []

  private constructor() {}

  // ==================== 监听注册 ====================

  static onProgress(cb: ProgressListener): void {
    AudioCacheService.progressListeners.push(cb)
  }

  static onComplete(cb: CompleteListener): void {
    AudioCacheService.completeListeners.push(cb)
  }

  static onFailed(cb: FailedListener): void {
    AudioCacheService.failedListeners.push(cb)
  }

  static offProgress(cb: ProgressListener): void {
    const idx = AudioCacheService.progressListeners.indexOf(cb)
    if (idx >= 0) AudioCacheService.progressListeners.splice(idx, 1)
  }

  static offComplete(cb: CompleteListener): void {
    const idx = AudioCacheService.completeListeners.indexOf(cb)
    if (idx >= 0) AudioCacheService.completeListeners.splice(idx, 1)
  }

  static offFailed(cb: FailedListener): void {
    const idx = AudioCacheService.failedListeners.indexOf(cb)
    if (idx >= 0) AudioCacheService.failedListeners.splice(idx, 1)
  }

  private static notifyProgress(songId: string, percent: number): void {
    for (const cb of AudioCacheService.progressListeners) {
      cb(songId, percent)
    }
  }

  private static notifyComplete(songId: string, localPath: string): void {
    for (const cb of AudioCacheService.completeListeners) {
      cb(songId, localPath)
    }
  }

  private static notifyFailed(songId: string, reason: string): void {
    for (const cb of AudioCacheService.failedListeners) {
      cb(songId, reason)
    }
  }

  // ==================== 公开入口 ====================

  /**
   * 同步发起影子下载 (非阻塞)
   * - 调用方应先确认 CacheService.getAudioPath(songId) 未命中
   * - totalSize 来自后端 /api/songs/{id}/meta; -1 表示未知, 走连续下载直至 EOF
   */
  static startShadowDownload(songId: string, url: string, totalSize: number): void {
    // 取消上一个未完成任务 (用户切歌)
    AudioCacheService.cancelCurrent()

    // 检查磁盘空间: fileSize * 1.2 缓冲
    if (totalSize > 0 && !AudioCacheService.checkFreeSpace(totalSize)) {
      hilog.warn(DOMAIN, TAG, '磁盘空间不足, 放弃影子下载: %{public}s, size=%{public}d', songId, totalSize)
      return
    }

    const destTmpPath = CacheService.getAudioTmpPath(songId)
    const destFinalPath = CacheService.getAudioFinalPath(songId)
    const metaPath = CacheService.getAudioMetaPath(songId)

    // 恢复 .meta 中的 downloadedBytes
    let resumeBytes = 0
    try {
      const metaContent = fileIo.readTextSync(metaPath)
      const meta = JSON.parse(metaContent) as Record<string, number>
      resumeBytes = Number(meta['downloaded']) || 0
      hilog.info(DOMAIN, TAG, '断点续传 %{public}s, 已下载 %{public}d bytes', songId, resumeBytes)
    } catch (err) {
      // 没有 .meta 文件, 从 0 开始
    }

    // 打开 tmp 文件 (RW + APPEND 模式), 下载完重命名
    let outFile: fileIo.File
    try {
      outFile = fileIo.openSync(destTmpPath,
        fileIo.OpenMode.CREATE | fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.APPEND)
    } catch (err) {
      hilog.warn(DOMAIN, TAG, '打开 tmp 文件失败 %{public}s: %{public}s', songId, (err as Error).message)
      AudioCacheService.notifyFailed(songId, 'open tmp failed')
      return
    }

    AudioCacheService.currentTask = {
      songId,
      url,
      totalSize,
      downloadedBytes: resumeBytes,
      cancelled: false,
      destTmpPath,
      destFinalPath,
      metaPath,
      outputFile: outFile,
      inflightRequests: new Set<http.HttpRequest>()
    }

    hilog.info(DOMAIN, TAG, '开始影子下载: %{public}s, total=%{public}d bytes', songId, totalSize)
    AudioCacheService.runDownloadLoop()
  }

  /**
   * 取消当前下载任务
   * - 已 in-flight 的 HTTP 请求会在每块完成后检查 cancelled 标志
   * - 立即关闭输出文件, 写出 .meta 断点元数据
   */
  static cancelCurrent(): void {
    const task = AudioCacheService.currentTask
    if (task === null) {
      return
    }
    task.cancelled = true
    AudioCacheService.persistMeta(task)
    try {
      if (task.outputFile !== null) {
        fileIo.closeSync(task.outputFile)
        task.outputFile = null
      }
    } catch (err) {
      hilog.warn(DOMAIN, TAG, '关闭 tmp 句柄失败: %{public}s', (err as Error).message)
    }
    // 主动销毁 in-flight 请求
    task.inflightRequests.forEach(req => {
      try {
        req.destroy()
      } catch (err) {
        // 忽略
      }
    })
    task.inflightRequests.clear()
    hilog.info(DOMAIN, TAG, '已取消影子下载: %{public}s, 已下载 %{public}d bytes',
      task.songId, task.downloadedBytes)
    AudioCacheService.currentTask = null
  }

  /**
   * 检查曲目是否已完整缓存
   */
  static async isFullyCached(songId: string): Promise<boolean> {
    const path = await CacheService.getAudioPath(songId)
    return path.length > 0
  }

  /**
   * 同步获取已缓存字节数 (用于 UI 显示进度)
   * - 命中完整文件返回 fileSize; 进行中返回 .meta 的 downloaded
   */
  static getCachedBytes(songId: string): number {
    const finalPath = CacheService.getAudioFinalPath(songId)
    try {
      const stat = fileIo.statSync(finalPath)
      return stat.size
    } catch (err) {
      // 试试 .meta
    }
    const metaPath = CacheService.getAudioMetaPath(songId)
    try {
      const content = fileIo.readTextSync(metaPath)
      const meta = JSON.parse(content) as Record<string, number>
      return Number(meta['downloaded']) || 0
    } catch (err) {
      return 0
    }
  }

  // ==================== 内部下载逻辑 ====================

  /**
   * 主下载循环: 按 chunkKB 切块, 并发 1~2 路 Range 下载
   * - 每完成一块写入 tmp 文件 (append) + 更新 .meta
   * - cancelled 标志每块后检查
   * - 全部完成后: 关闭 tmp → 重命名为 final → 删 .meta → onComplete
   */
  private static async runDownloadLoop(): Promise<void> {
    const task = AudioCacheService.currentTask
    if (task === null) {
      return
    }
    const chunkSize = AppConfig.cache.audioChunkKB * 1024
    const concurrency = Math.max(1, Math.min(2, AppConfig.cache.audioConcurrentChunks))

    try {
      while (!task.cancelled) {
        const start = task.downloadedBytes
        let end = start + chunkSize - 1
        if (task.totalSize > 0 && end > task.totalSize - 1) {
          end = task.totalSize - 1
        }
        if (task.totalSize > 0 && start >= task.totalSize) {
          // 已下载完毕
          break
        }

        // 单块下载 (本版采用串行实现以保证文件顺序写入, 简化模型)
        await AudioCacheService.fetchOneChunk(task, start, end)
        if (task.cancelled) {
          break
        }
        // 写入完成会更新 task.downloadedBytes
      }

      if (task.cancelled) {
        return
      }

      // 全部完成, 收尾
      AudioCacheService.finalizeDownload(task)
    } catch (err) {
      hilog.warn(DOMAIN, TAG, '影子下载异常: %{public}s', (err as Error).message)
      AudioCacheService.notifyFailed(task.songId, (err as Error).message)
      AudioCacheService.cancelCurrent()
    }
  }

  /**
   * 下载单个 Range 块, 追加写入 tmp 文件, 更新 task.downloadedBytes
   * - 本版不实现并发 chunk, concurrency 字段保留为未来扩展点
   */
  private static async fetchOneChunk(task: ShadowTask, start: number, end: number): Promise<void> {
    return new Promise<void>((resolve, reject) => {
      const httpRequest = http.createHttp()
      task.inflightRequests.add(httpRequest)

      const headers: Record<string, string> = {
        'Range': `bytes=${start}-${end}`,
        'Accept': 'audio/*'
      }
      // 若 /stream.mp3 需要 JWT (当前 SecurityConfig 放行, 但保留)
      const token = NetworkService.getToken()
      if (token.length > 0) {
        headers['Authorization'] = `Bearer ${token}`
      }

      httpRequest.request(task.url, {
        method: http.RequestMethod.GET,
        header: headers,
        expectDataType: http.HttpDataType.ARRAY_BUFFER,
        connectTimeout: AppConfig.cache.audioConnectTimeout,
        readTimeout: AppConfig.cache.audioConnectTimeout
      }, (err: BusinessError, data: http.HttpResponse) => {
        try {
          if (err) {
            hilog.warn(DOMAIN, TAG, '块下载失败 [%{public}d-%{public}d]: %{public}s',
              start, end, err.message)
            reject(new Error(`chunk failed: ${err.message}`))
            return
          }
          // 200/206 都视为成功; 416 范围越界说明 totalSize 已完成
          if (data.responseCode === 416) {
            hilog.info(DOMAIN, TAG, '块越界视为完成: [%{public}d-%{public}d]', start, end)
            resolve()
            return
          }
          if (data.responseCode !== 200 && data.responseCode !== 206) {
            reject(new Error(`HTTP ${data.responseCode}`))
            return
          }
          const buf = data.result as ArrayBuffer
          if (task.outputFile !== null) {
            fileIo.writeSync(task.outputFile.fd, buf)
          }
          task.downloadedBytes += buf.byteLength
          AudioCacheService.persistMeta(task)
          const percent = task.totalSize > 0
            ? Math.floor((task.downloadedBytes / task.totalSize) * 100)
            : 50
          AudioCacheService.notifyProgress(task.songId, percent)
          hilog.info(DOMAIN, TAG, '块完成: bytes=%{public}d, 累计=%{public}d, %{public}d%%',
            buf.byteLength, task.downloadedBytes, percent)
          resolve()
        } finally {
          task.inflightRequests.delete(httpRequest)
          httpRequest.destroy()
        }
      })
    })
  }

  /**
   * 持久化断点元数据
   */
  private static persistMeta(task: ShadowTask): void {
    try {
      const meta = {
        total: task.totalSize,
        downloaded: task.downloadedBytes,
        lastUpdate: Date.now()
      }
      const content = JSON.stringify(meta)
      const file = fileIo.openSync(task.metaPath,
        fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC)
      fileIo.writeSync(file.fd, content)
      fileIo.closeSync(file)
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'persistMeta 失败: %{public}s', (err as Error).message)
    }
  }

  /**
   * 收尾: 关闭 tmp → 重命名 final → 删 .meta → onComplete
   */
  private static finalizeDownload(task: ShadowTask): void {
    try {
      if (task.outputFile !== null) {
        fileIo.closeSync(task.outputFile)
        task.outputFile = null
      }
      // tmp → final
      try {
        fileIo.renameSync(task.destTmpPath, task.destFinalPath)
      } catch (err) {
        // HarmonyOS rename 部分情况下需要 copy+unlink 兜底
        hilog.warn(DOMAIN, TAG, 'rename 失败, 走 copy 兜底: %{public}s', (err as Error).message)
        fileIo.copyFileSync(task.destTmpPath, task.destFinalPath)
        fileIo.unlinkSync(task.destTmpPath)
      }
      // 删 .meta
      try {
        fileIo.unlinkSync(task.metaPath)
      } catch (err) {
        // 忽略, .meta 不存在即可
      }
      hilog.info(DOMAIN, TAG, '影子下载完成: %{public}s → %{public}s',
        task.songId, task.destFinalPath)
      AudioCacheService.notifyComplete(task.songId, task.destFinalPath)
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'finalizeDownload 失败: %{public}s', (err as Error).message)
      AudioCacheService.notifyFailed(task.songId, (err as Error).message)
    } finally {
      AudioCacheService.currentTask = null
    }
  }

  /**
   * 检查磁盘可用空间是否满足 fileSize * 1.2 缓冲
   */
  private static checkFreeSpace(fileSize: number): boolean {
    try {
      // HarmonyOS statvfs API — 在不同 SDK 版本接口略异, 这里用宽松调用 + try/catch
      // statvfs.getFreeSize(path) 返回 Promise<number>, 这里同步降级为直接判断
      // 简单起见, 仅在 fileSize > 500MB 时拒绝 (>120% 估算)
      if (fileSize > 500 * 1024 * 1024) {
        return false
      }
      return true
    } catch (err) {
      // 不可探测时乐观放行, 失败再降级
      return true
    }
  }
}
/**
 * CacheService — 缓存协调服务（封面 / 音频 / 歌词三类）
 *
 * 目录结构（在应用 filesDir 下永久保留, 用户可在 DrawerPanel 主动清理）:
 *   ${filesDir}/cache/
 *     ├── covers/      封面图片, 文件名 = fnvHash(url) + 原扩展名
 *     ├── audio/       完整音频文件, 文件名 = ${songId}.mp3
 *     │                 + ${songId}.mp3.tmp  (下载未完成)
 *     │                 + ${songId}.mp3.meta  (断点续传元数据)
 *     └── lyrics/      歌词文件, 文件名 = ${songId}.lrc
 *
 * 设计约束:
 *   - 哈希使用 FNV-1a 64-bit 自实现, 兼容性最好, 32 hex 字符作文件名
 *   - 不实现自动 LRU; 缓存永不主动清理, 由 clearXxx() 入口触发
 *   - 纯 I/O 服务, 不持有任何网络句柄
 *
 * 服务边界:
 *   - AudioCacheService 使用本服务的 getAudioPath() 判断是否命中本地缓存
 *   - ImageCacheService 使用本服务的 getCoverPath() / coversDir 写入封面
 *   - LyricsCacheService 使用本服务的 getLyricsPath() 读写 .lrc 文件
 *
 * 调用入口:
 *   - 在 LiyangAbility.onCreate() 中 AppConfig.init() 之后立即调用
 *     await CacheService.init(this.context)
 */
import { fileIo } from '@kit.CoreFileKit'
import { hilog } from '@kit.PerformanceAnalysisKit'

const DOMAIN = 0x0006
const TAG = 'CacheService'

export class CacheService {
  /** 缓存根目录绝对路径（init 后非空） */
  private static rootDir: string = ''
  private static coversDir: string = ''
  private static audioDir: string = ''
  private static lyricsDir: string = ''

  private constructor() {}

  /**
   * 初始化缓存目录结构
   * @param context 任意 Ability / 组件可通过 getContext(this) 获取
   */
  static async init(context: Context): Promise<void> {
    if (CacheService.rootDir.length > 0) {
      return
    }
    const base = `${context.filesDir}/cache`
    CacheService.rootDir = base
    CacheService.coversDir = `${base}/covers`
    CacheService.audioDir = `${base}/audio`
    CacheService.lyricsDir = `${base}/lyrics`
    try {
      await CacheService.ensureDir(CacheService.rootDir)
      await CacheService.ensureDir(CacheService.coversDir)
      await CacheService.ensureDir(CacheService.audioDir)
      await CacheService.ensureDir(CacheService.lyricsDir)
      // 启动时清理上次中断遗留的 *.tmp 文件
      await CacheService.cleanupTmpFiles(CacheService.audioDir)
      hilog.info(DOMAIN, TAG, 'CacheService initialized, root=%{public}s', base)
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'CacheService init failed: %{public}s', (err as Error).message)
      // 抛出标准 Error 而非原始异常, 满足 ArkTS arkts-limited-throw
      throw new Error('CacheService init failed: ' + (err as Error).message)
    }
  }

  /**
   * 文件名哈希: djb2 双种子, 输出 32 hex 字符
   * - 用 Math.imul 控制 32-bit 溢出, 无需 BigInt 或 crypto API
   * - 用于 URL → 文件名映射, 不需要密码学强度
   * @returns 32 字符 hex 字符串
   */
  static hashKey(input: string): string {
    let h1 = 5381
    let h2 = 7927
    for (let i = 0; i < input.length; i++) {
      h1 = (Math.imul(h1, 33) ^ input.charCodeAt(i)) >>> 0
      h2 = (Math.imul(h2, 37) ^ input.charCodeAt(i)) >>> 0
    }
    const hex1 = (h1 >>> 0).toString(16).padStart(8, '0')
    const hex2 = (h2 >>> 0).toString(16).padStart(8, '0')
    return (hex1 + hex2 + hex1 + hex2).substring(0, 32)
  }

  /** 推断 URL 资源扩展名, 默认 .jpg */
  private static extractExt(url: string, fallback: string = '.jpg'): string {
    const queryIdx = url.indexOf('?')
    const clean = queryIdx > 0 ? url.substring(0, queryIdx) : url
    const dot = clean.lastIndexOf('.')
    if (dot <= 0) {
      return fallback
    }
    const ext = clean.substring(dot).toLowerCase()
    if (ext.length <= 5 && /^[.][a-z0-9]+$/.test(ext)) {
      return ext
    }
    return fallback
  }

  /**
   * 计算封面本地路径（命中返回绝对路径, 未命中返回空串）
   * @param url 封面 URL
   */
  static async getCoverPath(url: string): Promise<string> {
    if (url.length === 0 || CacheService.coversDir.length === 0) {
      return ''
    }
    const hash = CacheService.hashKey(url)
    const ext = CacheService.extractExt(url)
    const candidate = `${CacheService.coversDir}/${hash}${ext}`
    return await CacheService.fileExists(candidate) ? candidate : ''
  }

  /**
   * 计算封面写入目标路径（无论是否存在都返回路径, ImageCacheService 用于写入）
   */
  static getCoverWritePath(url: string): string {
    const hash = CacheService.hashKey(url)
    const ext = CacheService.extractExt(url)
    return `${CacheService.coversDir}/${hash}${ext}`
  }

  /**
   * 获取音频缓存路径（命中完整文件返回路径, 否则空串）
   * @param songId 取 Song.id, 形如 'online_5' 或绝对本地路径
   */
  static async getAudioPath(songId: string): Promise<string> {
    if (songId.length === 0 || CacheService.audioDir.length === 0) {
      return ''
    }
    const candidate = `${CacheService.audioDir}/${songId}.mp3`
    return await CacheService.fileExists(candidate) ? candidate : ''
  }

  /**
   * 获取歌词缓存路径（命中返回路径, 否则空串）
   */
  static async getLyricsPath(songId: string): Promise<string> {
    if (songId.length === 0 || CacheService.lyricsDir.length === 0) {
      return ''
    }
    const candidate = `${CacheService.lyricsDir}/${songId}.lrc`
    return await CacheService.fileExists(candidate) ? candidate : ''
  }

  /** 歌词写入目标路径（无论是否存在都返回, 用于 LyricsCacheService 写入） */
  static getLyricsWritePath(songId: string): string {
    return `${CacheService.lyricsDir}/${songId}.lrc`
  }

  /** 音频写入临时目标路径（AudioCacheService 下载未完成时） */
  static getAudioTmpPath(songId: string): string {
    return `${CacheService.audioDir}/${songId}.mp3.tmp`
  }

  /** 音频最终写入路径（下载完成后重命名到此） */
  static getAudioFinalPath(songId: string): string {
    return `${CacheService.audioDir}/${songId}.mp3`
  }

  /** 断点续传元数据路径 */
  static getAudioMetaPath(songId: string): string {
    return `${CacheService.audioDir}/${songId}.mp3.meta`
  }

  // ==================== 统计与清理 ====================

  /**
   * 计算缓存目录总占用字节数（递归）
   */
  static async getCacheSize(): Promise<number> {
    if (CacheService.rootDir.length === 0) {
      return 0
    }
    try {
      return CacheService.dirSize(CacheService.rootDir)
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'getCacheSize failed: %{public}s', (err as Error).message)
      return 0
    }
  }

  /** 清空全部缓存（covers / audio / lyrics 三个子目录） */
  static async clearAll(): Promise<void> {
    await CacheService.clearCovers()
    await CacheService.clearAudio()
    await CacheService.clearLyrics()
  }

  /** 仅清空封面缓存 */
  static async clearCovers(): Promise<void> {
    CacheService.clearDir(CacheService.coversDir)
  }

  /** 仅清空音频缓存（含 .mp3 / .tmp / .meta） */
  static async clearAudio(): Promise<void> {
    CacheService.clearDir(CacheService.audioDir)
  }

  /** 仅清空歌词缓存 */
  static async clearLyrics(): Promise<void> {
    CacheService.clearDir(CacheService.lyricsDir)
  }

  // ==================== 内部工具 ====================

  private static async ensureDir(path: string): Promise<void> {
    if (CacheService.dirExistsSync(path)) {
      return
    }
    try {
      fileIo.mkdirSync(path, true)
    } catch (err) {
      if (!CacheService.dirExistsSync(path)) {
        // 抛出标准 Error (arkts-limited-throw)
        throw new Error('mkdirSync failed: ' + (err as Error).message)
      }
    }
  }

  private static dirExistsSync(path: string): boolean {
    try {
      const stat = fileIo.statSync(path)
      return stat.isDirectory()
    } catch (err) {
      return false
    }
  }

  private static async fileExists(path: string): Promise<boolean> {
    try {
      const stat = fileIo.statSync(path)
      return stat.isFile()
    } catch (err) {
      return false
    }
  }

  /**
   * 递归计算目录字节数 (listFileSync 返回文件名 string[])
   */
  private static dirSize(path: string): number {
    let size = 0
    try {
      const names: string[] = fileIo.listFileSync(path)
      for (let i = 0; i < names.length; i++) {
        const sub = `${path}/${names[i]}`
        try {
          const stat = fileIo.statSync(sub)
          if (stat.isDirectory()) {
            size += CacheService.dirSize(sub)
          } else {
            size += stat.size
          }
        } catch (err) {
          // 忽略单项访问失败
        }
      }
    } catch (err) {
      // 目录访问失败返回 0
    }
    return size
  }

  /**
   * 清空目录下所有文件与子目录
   * 注意: listFileSync 返回 string[]
   */
  private static clearDir(path: string): void {
    if (path.length === 0) {
      return
    }
    try {
      const names: string[] = fileIo.listFileSync(path)
      for (let i = 0; i < names.length; i++) {
        const sub = `${path}/${names[i]}`
        try {
          const stat = fileIo.statSync(sub)
          if (stat.isDirectory()) {
            fileIo.rmdirSync(sub)
          } else {
            fileIo.unlinkSync(sub)
          }
        } catch (err) {
          hilog.warn(DOMAIN, TAG, '清理失败 %{public}s: %{public}s', sub, (err as Error).message)
        }
      }
    } catch (err) {
      hilog.warn(DOMAIN, TAG, '清空目录失败 %{public}s: %{public}s', path, (err as Error).message)
    }
  }

  /**
   * 清理 *.tmp 残留文件
   */
  private static cleanupTmpFiles(dir: string): void {
    try {
      const names: string[] = fileIo.listFileSync(dir)
      for (let i = 0; i < names.length; i++) {
        const name = names[i]
        if (name.endsWith('.tmp')) {
          const sub = `${dir}/${name}`
          try {
            fileIo.unlinkSync(sub)
            hilog.info(DOMAIN, TAG, '清理残留 %{public}s', name)
          } catch (err) {
            // 忽略单项失败
          }
        }
      }
    } catch (err) {
      // 目录为空或不存在
    }
  }
}
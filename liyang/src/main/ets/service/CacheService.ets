/**
 * CacheService — 缓存协调服务（封面 / 音频 / 歌词三类）
 *
 * 目录结构（在应用 filesDir 下永久保留, 用户可在 DrawerPanel 主动清理）:
 *   ${filesDir}/cache/
 *     ├── covers/      封面图片, 文件名 = sha256(url).截16B.hex + 原扩展名
 *     ├── audio/       完整音频文件, 文件名 = ${songId}.mp3
 *     │                 + ${songId}.mp3.tmp  (下载未完成)
 *     │                 + ${songId}.mp3.meta  (断点续传元数据)
 *     └── lyrics/      歌词文件, 文件名 = ${songId}.lrc
 *
 * 设计约束:
 *   - 文件名哈希使用 SHA-256 截 16 字节 hex, 规避 MD5 弱算法告警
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
import { buffer } from '@kit.ArkTS'
import { cryptoFramework } from '@kit.CryptoArchitectureKit'
import { hilog } from '@kit.PerformanceAnalysisKit'

const DOMAIN = 0x0006
const TAG = 'CacheService'

interface OneTimeListener { }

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
      throw err
    }
  }

  /**
   * SHA-256(url) 截前 16 字节转 hex, 用作封面文件名
   * - 规避 MD5 在部分 SDK 版本的弱算法告警
   * @param input URL 或任意唯一标识字符串
   * @returns 32 字符 hex 字符串
   */
  static async hashKey(input: string): Promise<string> {
    try {
      const md = cryptoFramework.createMd('SHA256')
      const inBlob: cryptoFramework.DataBlob = { data: buffer.from(input, 'utf-8').buffer }
      md.updateSync(inBlob)
      const out = md.digestFinalSync()
      // 截前 16 字节 → 32 hex 字符
      const fullHex = buffer.from(out.data).toString('hex')
      return fullHex.substring(0, 32)
    } catch (err) {
      // SHA-256 不可用时降级为简单哈希（确保返回 32 hex 字符）
      hilog.warn(DOMAIN, TAG, 'SHA-256 不可用, 降级长字符串哈希: %{public}s', (err as Error).message)
      return CacheService.fallbackHash(input)
    }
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
    const hash = await CacheService.hashKey(url)
    const ext = CacheService.extractExt(url)
    const candidate = `${CacheService.coversDir}/${hash}${ext}`
    return await CacheService.fileExists(candidate) ? candidate : ''
  }

  /**
   * 计算封面写入目标路径（无论是否存在都返回路径, ImageCacheService 用于写入）
   */
  static async getCoverWritePath(url: string): Promise<string> {
    const hash = await CacheService.hashKey(url)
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
      return await CacheService.dirSize(CacheService.rootDir)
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
    await CacheService.clearDir(CacheService.coversDir)
  }

  /** 仅清空音频缓存（含 .mp3 / .tmp / .meta） */
  static async clearAudio(): Promise<void> {
    await CacheService.clearDir(CacheService.audioDir)
  }

  /** 仅清空歌词缓存 */
  static async clearLyrics(): Promise<void> {
    await CacheService.clearDir(CacheService.lyricsDir)
  }

  // ==================== 内部工具 ====================

  private static async ensureDir(path: string): Promise<void> {
    if (await CacheService.dirExists(path)) {
      return
    }
    try {
      fileIo.mkdirSync(path, true)
    } catch (err) {
      if (!await CacheService.dirExists(path)) {
        throw err
      }
    }
  }

  private static async dirExists(path: string): Promise<boolean> {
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

  private static dirSizeSync(path: string): number {
    let size = 0
    try {
      const iter = fileIo.listFileSync(path)
      for (let i = 0; i < iter.length; i++) {
        const entry = iter[i]
        const sub = `${path}/${entry.name}`
        try {
          const stat = fileIo.statSync(sub)
          if (stat.isDirectory()) {
            size += CacheService.dirSizeSync(sub)
          } else {
            size += stat.size
          }
        } catch (err) {
          // 跳过无法访问的项
        }
      }
    } catch (err) {
      // 目录访问失败返回0
    }
    return size
  }

  private static async dirSize(path: string): Promise<number> {
    return CacheService.dirSizeSync(path)
  }

  private static async clearDir(path: string): Promise<void> {
    if (path.length === 0) {
      return
    }
    try {
      const iter = fileIo.listFileSync(path)
      for (let i = 0; i < iter.length; i++) {
        const sub = `${path}/${iter[i].name}`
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

  private static async cleanupTmpFiles(dir: string): Promise<void> {
    try {
      const iter = fileIo.listFileSync(dir)
      for (let i = 0; i < iter.length; i++) {
        if (iter[i].name.endsWith('.tmp')) {
          const sub = `${dir}/${iter[i].name}`
          try {
            fileIo.unlinkSync(sub)
            hilog.info(DOMAIN, TAG, '清理残留 %{public}s', iter[i].name)
          } catch (err) {
            // 忽略
          }
        }
      }
    } catch (err) {
      // 目录为空或不存在
    }
  }

  /**
   * 降级哈希: SHA-256 不可用时使用 — 取 32 字符 hex（FNV-1a 64-bit）
   * 不需要密码学强度, 仅用作文件名冲突避免
   */
  private static fallbackHash(input: string): string {
    const buf = buffer.from(input, 'utf-8')
    let h1 = 0x811C9DC5
    let h2 = 0x1000193
    const bytes = new Uint8Array(buf.buffer)
    for (let i = 0; i < bytes.length; i++) {
      h1 ^= bytes[i]
      // FNV prime 16777619
      h1 = Math.imul(h1, 0x01000193) >>> 0
      h2 ^= bytes[i]
      h2 = Math.imul(h2, 0x01000193) >>> 0
    }
    // 拼成 16 字节 hex (32 字符), 与 SHA-256 截 16B 输出格式一致
    const part1 = h1.toString(16).padStart(8, '0')
    const part2 = h2.toString(16).padStart(8, '0')
    return (part1 + part2 + part1 + part2).substring(0, 32)
  }
}
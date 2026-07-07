/**
 * LyricsCacheService — 歌词缓存服务
 *
 * 职责: 统一在线 + 本地扫描歌曲的歌词加载入口, 缓存命中本地 .lrc 文件
 *
 * 策略链 (按顺序尝试):
 *   1. ${filesDir}/cache/lyrics/${songId}.lrc  →  缓存命中 (覆盖在线 + 本地)
 *   2. 本地扫描歌曲 (source === 0): ${song.filePath.replace(suffix, '.lrc')} 兜底
 *   3. 在线歌曲 (source === 1): 后端 /api/songs/{backendId}/lyrics (本期占位, 后续 Phase E2)
 *   4. 全部失败: 返回 null, LyricsView 显示「暂无歌词」
 *
 * 命中后写入 cache/lyrics/{songId}.lrc, 二次加载零网络
 *
 * 后期 Phase E2 联调后端歌词内容后, 此服务无需改动 — 自动落盘到缓存
 */
import { fileIo } from '@kit.CoreFileKit'
import { hilog } from '@kit.PerformanceAnalysisKit'
import { CacheService } from './CacheService'

const DOMAIN = 0x000F
const TAG = 'LyricsCacheService'

export class LyricsCacheService {
  private constructor() {}

  /**
   * 获取歌词文本 (LRC 格式)
   * @param song 当前播放歌曲
   * @returns LRC 文本; null 表示无歌词
   */
  static async getLyrics(song: SongLike): Promise<string | null> {
    if (song.id.length === 0) {
      return null
    }
    // 1. 缓存命中
    try {
      const cachedPath = await CacheService.getLyricsPath(song.id)
      if (cachedPath.length > 0) {
        const content = fileIo.readTextSync(cachedPath)
        if (content.length > 0) {
          hilog.info(DOMAIN, TAG, '命中缓存: %{public}s', song.id)
          return content
        }
      }
    } catch (err) {
      hilog.warn(DOMAIN, TAG, '读取缓存失败: %{public}s', (err as Error).message)
    }

    // 2. 本地扫描歌曲 — 走 .lrc 后缀替换兜底
    if (song.source === 0 && song.filePath.startsWith('/')) {
      return LyricsCacheService.tryLocalLrc(song)
    }

    // 3. 在线歌曲 — 本期占位, 后续 Phase E2 接入后端 /lyrics
    if (song.source === 1) {
      hilog.info(DOMAIN, TAG, '在线歌曲歌词暂未联调, 留待 Phase E2: %{public}s', song.id)
      return null
    }

    return null
  }

  /**
   * 本地扫描歌曲路径替换为 .lrc 后缀, 尝试读取
   */
  private static tryLocalLrc(song: SongLike): string | null {
    const lastDot = song.filePath.lastIndexOf('.')
    const lrcPath = lastDot > 0
      ? `${song.filePath.substring(0, lastDot)}.lrc`
      : `${song.filePath}.lrc`
    try {
      const content = fileIo.readTextSync(lrcPath)
      if (content.length > 0) {
        hilog.info(DOMAIN, TAG, '本地 .lrc 命中: %{public}s', lrcPath)
        // 同步落盘到缓存目录, 后续直接命中
        LyricsCacheService.persistToCache(song.id, content)
        return content
      }
    } catch (err) {
      // 无本地 .lrc 文件, 返回 null
    }
    return null
  }

  /**
   * 将 LRC 文本写入缓存目录
   * - 后续 Phase E2 拉云歌词后也复用此方法
   */
  static persistToCache(songId: string, lrcContent: string): void {
    try {
      const writePath = CacheService.getLyricsWritePath(songId)
      const file = fileIo.openSync(writePath,
        fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC)
      fileIo.writeSync(file.fd, lrcContent)
      fileIo.closeSync(file)
      hilog.info(DOMAIN, TAG, '歌词已落盘: %{public}s', songId)
    } catch (err) {
      hilog.warn(DOMAIN, TAG, '歌词落盘失败: %{public}s', (err as Error).message)
    }
  }
}

/**
 * 简化的 Song 字段视图 — 避免循环依赖 Song 模块
 * 仅取 LyricsCacheService 关心的字段
 */
interface SongLike {
  id: string
  filePath: string
  source: number
}
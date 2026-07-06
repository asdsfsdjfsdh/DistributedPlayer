import { fileIo } from '@kit.CoreFileKit'
import { BusinessError } from '@kit.BasicServicesKit'
import { hilog } from '@kit.PerformanceAnalysisKit'
import { Song } from '../model/Song'
import { DatabaseService } from './DatabaseService'

const DOMAIN = 0x0010
const TAG = 'FileScanService'

const AUDIO_EXTENSIONS: string[] = [
  '.mp3', '.flac', '.wav', '.aac', '.ogg', '.m4a', '.wma', '.ape', '.wv', '.opus'
]

const DEFAULT_SCAN_PATHS: string[] = [
  '/storage/media/100/local/files/Music/',
  '/storage/media/100/local/files/Download/'
]

/**
 * 本地音频文件扫描服务
 * - 递归遍历预设目录，按扩展名过滤音频文件
 * - 从文件名提取标题，歌手/专辑设为默认值
 * - 扫描结果写入 song 表（source=0）
 */
export class FileScanService {

  /**
   * 全量扫描：清除旧数据 → 遍历预设目录 + 额外目录 → 批量写入
   * @param extraPaths 额外扫描路径（如应用沙箱目录），与默认路径合并
   * @returns 本次扫描发现的歌曲列表
   */
  static async scan(extraPaths?: string[]): Promise<Song[]> {
    hilog.info(DOMAIN, TAG, 'Starting file scan...')

    await DatabaseService.deleteAllLocalSongs()

    const allSongs: Song[] = []
    const allPaths: string[] = [...DEFAULT_SCAN_PATHS]
    if (extraPaths) {
      allPaths.push(...extraPaths)
    }

    for (const scanPath of allPaths) {
      try {
        const songs = await FileScanService.scanDirectory(scanPath)
        allSongs.push(...songs)
      } catch (err) {
        hilog.warn(DOMAIN, TAG, 'Skip path: %{public}s, reason: %{public}s',
          scanPath, (err as Error).message)
      }
    }

    if (allSongs.length > 0) {
      await DatabaseService.insertSongs(allSongs)
      hilog.info(DOMAIN, TAG, 'Scan complete. Found %{public}d songs.', allSongs.length)
    } else {
      hilog.warn(DOMAIN, TAG, 'No audio files found in scan paths.')
    }

    return allSongs
  }

  /**
   * 扫描指定目录（递归）
   */
  static async scanDirectory(dirPath: string): Promise<Song[]> {
    const songs: Song[] = []
    let entries: string[]

    try {
      entries = await fileIo.listFile(dirPath)
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'Cannot list directory %{public}s: %{public}s',
        dirPath, (err as Error).message)
      return songs
    }

    for (const entry of entries) {
      const fullPath = `${dirPath}/${entry}`
      try {
        const fileStat = await fileIo.stat(fullPath)

        if (fileStat.isDirectory()) {
          const subSongs = await FileScanService.scanDirectory(fullPath)
          songs.push(...subSongs)
        } else if (FileScanService.isAudioFile(entry)) {
          const song = FileScanService.buildSongFromFile(fullPath, entry)
          songs.push(song)
        }
      } catch (err) {
        hilog.warn(DOMAIN, TAG, 'Skip file: %{public}s', fullPath)
      }
    }

    return songs
  }

  private static isAudioFile(filename: string): boolean {
    const dotIndex = filename.lastIndexOf('.')
    if (dotIndex < 0) {
      return false
    }
    const ext = filename.substring(dotIndex).toLowerCase()
    return AUDIO_EXTENSIONS.includes(ext)
  }

  private static buildSongFromFile(filePath: string, filename: string): Song {
    const dotIndex = filename.lastIndexOf('.')
    const title = dotIndex > 0 ? filename.substring(0, dotIndex) : filename

    return Song.create({
      id: filePath,
      title: title,
      artist: '未知歌手',
      album: '未知专辑',
      duration: 0,
      filePath: filePath,
      coverUrl: '',
      source: 0,
      scanTime: Date.now()
    })
  }

  /**
   * 从数据库读取已扫描的全部本地歌曲（不触发文件系统扫描）
   */
  static async getScannedSongs(): Promise<Song[]> {
    return DatabaseService.getAllSongs()
  }
}

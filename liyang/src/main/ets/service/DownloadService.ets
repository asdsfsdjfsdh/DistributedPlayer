/**
 * DownloadService — 用户主动下载管理器
 *
 * - 使用 @ohos.net.http 分段下载音频文件
 * - 存储到 ${filesDir}/downloads/ 持久化目录
 * - 通过 AppStorage 'downloadTasks' 全局 Map 暴露下载状态供 UI 绑定
 * - 单任务顺序下载，切换任务自动取消上一个
 */
import { http } from '@kit.NetworkKit'
import { fileIo } from '@kit.CoreFileKit'
import { BusinessError } from '@kit.BasicServicesKit'
import { hilog } from '@kit.PerformanceAnalysisKit'
import { AppConfig } from '../common/AppConfig'
import { NetworkService } from './NetworkService'
import { DatabaseService } from './DatabaseService'
import { Song } from '../model/Song'
import { DownloadTask, DownloadStatus } from '../model/DownloadTask'

const DOMAIN = 0x0015
const TAG = 'DownloadService'

const DOWNLOAD_DIR = 'downloads'
const CHUNK_SIZE = 256 * 1024

let downloadTasks: Map<string, DownloadTask> = new Map()

export class DownloadService {
  private static currentSongId: string = ''
  private static cancelled: boolean = false
  private static downloadsDir: string = ''

  static init(context: Context): void {
    DownloadService.downloadsDir = `${context.filesDir}/${DOWNLOAD_DIR}`
    try {
      fileIo.mkdirSync(DownloadService.downloadsDir, true)
    } catch (_) {
    }
  }

  static getTasks(): Map<string, DownloadTask> {
    return downloadTasks
  }

  static getTask(songId: string): DownloadTask | undefined {
    return downloadTasks.get(songId)
  }

  static isDownloading(songId: string): boolean {
    const task = downloadTasks.get(songId)
    return task !== undefined && task.status === DownloadStatus.DOWNLOADING
  }

  static isDownloaded(songId: string): boolean {
    const task = downloadTasks.get(songId)
    if (task !== undefined && task.status === DownloadStatus.COMPLETED) {
      return true
    }
    const filePath = DownloadService.getDownloadPath(songId)
    try {
      fileIo.statSync(filePath)
      return true
    } catch (_) {
      return false
    }
  }

  static getDownloadPath(songId: string): string {
    return `${DownloadService.downloadsDir}/${songId}.mp3`
  }

  static startDownload(
    backendId: number,
    songId: string,
    title: string,
    artist: string,
    coverUrl: string
  ): void {
    if (DownloadService.currentSongId === songId &&
        downloadTasks.get(songId)?.status === DownloadStatus.DOWNLOADING) {
      return
    }

    DownloadService.cancelCurrent()

    const task = downloadTasks.get(songId)
    if (task !== undefined && task.status === DownloadStatus.COMPLETED) {
      return
    }

    const newTask = new DownloadTask()
    newTask.songId = songId
    newTask.backendId = backendId
    newTask.title = title
    newTask.artist = artist
    newTask.coverUrl = coverUrl
    newTask.status = DownloadStatus.DOWNLOADING
    newTask.progress = 0
    newTask.filePath = DownloadService.getDownloadPath(songId)

    downloadTasks.set(songId, newTask)
    DownloadService.currentSongId = songId
    DownloadService.cancelled = false

    DownloadService.runDownload(songId)
  }

  static cancelDownload(songId: string): void {
    if (DownloadService.currentSongId === songId) {
      DownloadService.cancelled = true
    }
    const task = downloadTasks.get(songId)
    if (task !== undefined) {
      task.status = DownloadStatus.PENDING
      task.progress = 0
      downloadTasks.set(songId, task)
    }
  }

  static removeDownload(songId: string): void {
    const filePath = DownloadService.getDownloadPath(songId)
    try {
      fileIo.unlinkSync(filePath)
    } catch (_) {
    }
    downloadTasks.delete(songId)
    DatabaseService.deleteSong(`download_${songId}`).catch((_: Error) => {})
  }

  static clearAllDownloads(): void {
    DownloadService.cancelCurrent()
    try {
      const entries = fileIo.listFileSync(DownloadService.downloadsDir)
      for (const entry of entries) {
        try {
          fileIo.unlinkSync(`${DownloadService.downloadsDir}/${entry}`)
        } catch (_) {
        }
      }
    } catch (_) {
    }
    downloadTasks.clear()
  }

  static getDownloadCount(): number {
    let count = 0
    downloadTasks.forEach((task: DownloadTask) => {
      if (task.status === DownloadStatus.COMPLETED) {
        count++
      }
    })
    if (count === 0) {
      try {
        const entries = fileIo.listFileSync(DownloadService.downloadsDir)
        count = entries.length
      } catch (_) {
      }
    }
    return count
  }

  private static cancelCurrent(): void {
    if (DownloadService.currentSongId.length > 0) {
      DownloadService.cancelled = true
      const task = downloadTasks.get(DownloadService.currentSongId)
      if (task !== undefined && task.status === DownloadStatus.DOWNLOADING) {
        task.status = DownloadStatus.PENDING
        downloadTasks.set(DownloadService.currentSongId, task)
      }
      DownloadService.currentSongId = ''
    }
  }

  private static async runDownload(songId: string): Promise<void> {
    const task = downloadTasks.get(songId)
    if (task === undefined) {
      return
    }

    const url = `${AppConfig.apiBaseUrl}/api/songs/${task.backendId}/download`
    const destPath = DownloadService.getDownloadPath(songId)
    const tmpPath = `${destPath}.tmp`

    let outFile: fileIo.File | null = null
    try {
      outFile = fileIo.openSync(tmpPath,
        fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC)
    } catch (err) {
      hilog.warn(DOMAIN, TAG, '打开下载文件失败: %{public}s', (err as Error).message)
      DownloadService.failTask(songId, '文件创建失败')
      return
    }

    try {
      const resp = await DownloadService.fetchFull(url)
      if (DownloadService.cancelled) {
        fileIo.closeSync(outFile)
        fileIo.unlinkSync(tmpPath)
        return
      }

      const buffer = resp as ArrayBuffer
      task.totalBytes = buffer.byteLength
      task.downloadedBytes = buffer.byteLength
      task.progress = 100

      fileIo.writeSync(outFile.fd, buffer)
      fileIo.closeSync(outFile)
      outFile = null

      fileIo.renameSync(tmpPath, destPath)

      task.status = DownloadStatus.COMPLETED
      task.filePath = destPath
      downloadTasks.set(songId, task)

      const song = Song.create({
        id: `download_${songId}`,
        title: task.title,
        artist: task.artist,
        album: '',
        duration: 0,
        filePath: destPath,
        coverUrl: task.coverUrl,
        source: 2,
        scanTime: Date.now()
      })
      await DatabaseService.insertSong(song)

      hilog.info(DOMAIN, TAG, '下载完成: %{public}s → %{public}s', task.title, destPath)
    } catch (err) {
      if (outFile !== null) {
        fileIo.closeSync(outFile)
      }
      try { fileIo.unlinkSync(tmpPath) } catch (_) {}
      hilog.warn(DOMAIN, TAG, '下载失败: %{public}s', (err as Error).message)
      DownloadService.failTask(songId, (err as Error).message)
    } finally {
      if (DownloadService.currentSongId === songId) {
        DownloadService.currentSongId = ''
      }
    }
  }

  private static fetchFull(url: string): Promise<ArrayBuffer> {
    return new Promise<ArrayBuffer>((resolve, reject) => {
      const httpRequest = http.createHttp()
      const headers: Record<string, string> = {
        'Accept': 'audio/*'
      }
      const token = NetworkService.getToken()
      if (token.length > 0) {
        headers['Authorization'] = `Bearer ${token}`
      }

      httpRequest.request(url, {
        method: http.RequestMethod.GET,
        header: headers,
        expectDataType: http.HttpDataType.ARRAY_BUFFER,
        connectTimeout: 60000,
        readTimeout: 300000
      }, (err: BusinessError, data: http.HttpResponse) => {
        if (err) {
          reject(new Error(`下载请求失败: ${err.message}`))
          httpRequest.destroy()
          return
        }
        if (data.responseCode !== 200) {
          reject(new Error(`HTTP ${data.responseCode}`))
          httpRequest.destroy()
          return
        }
        const buf = data.result as ArrayBuffer
        resolve(buf)
        httpRequest.destroy()
      })
    })
  }

  private static failTask(songId: string, reason: string): void {
    const task = downloadTasks.get(songId)
    if (task !== undefined) {
      task.status = DownloadStatus.FAILED
      task.errorMsg = reason
      downloadTasks.set(songId, task)
    }
  }
}

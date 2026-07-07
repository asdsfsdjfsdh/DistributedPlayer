import { media } from '@kit.MediaKit'
import { fileIo } from '@kit.CoreFileKit'
import { BusinessError } from '@kit.BasicServicesKit'
import { hilog } from '@kit.PerformanceAnalysisKit'
import { Song } from '../model/Song'
import { AppConfig } from '../common/AppConfig'
import { CacheService } from './CacheService'
import { AudioCacheService } from './AudioCacheService'
import { NetworkService } from './NetworkService'

const DOMAIN = 0x000A
const TAG = 'AudioService'

export enum AudioState {
  IDLE = 'idle',
  LOADING = 'loading',
  READY = 'ready',
  PLAYING = 'playing',
  PAUSED = 'paused',
  COMPLETED = 'completed',
  STOPPED = 'stopped',
  ERROR = 'error'
}

type StateCallback = (state: AudioState) => void
type ProgressCallback = (currentTime: number, duration: number) => void

/**
 * 音频播放服务 — AVPlayer 封装
 * - 单例模式，管理播放状态机、播放列表、进度回调
 * - 通过 fdSrc 加载本地音频文件
 * - 自动切歌：当前歌曲播完 → 播放下一首
 */
export class AudioService {
  private static avPlayer: media.AVPlayer | null = null
  private static audioState: AudioState = AudioState.IDLE
  private static playlist: Song[] = []
  private static currentIndex: number = -1
  private static currentTime: number = 0
  private static duration: number = 0

  private static stateListeners: StateCallback[] = []
  private static progressListeners: ProgressCallback[] = []
  /** 上一个 fdSrc 文件描述符, 切歌时关闭防止泄漏 (B4) */
  private static lastFd: number = -1

  static addStateListener(cb: StateCallback): void {
    AudioService.stateListeners.push(cb)
  }

  static removeStateListener(cb: StateCallback): void {
    const idx = AudioService.stateListeners.indexOf(cb)
    if (idx >= 0) {
      AudioService.stateListeners.splice(idx, 1)
    }
  }

  static addProgressListener(cb: ProgressCallback): void {
    AudioService.progressListeners.push(cb)
  }

  static removeProgressListener(cb: ProgressCallback): void {
    const idx = AudioService.progressListeners.indexOf(cb)
    if (idx >= 0) {
      AudioService.progressListeners.splice(idx, 1)
    }
  }

  private static notifyStateListeners(state: AudioState): void {
    for (const cb of AudioService.stateListeners) {
      cb(state)
    }
  }

  private static notifyProgressListeners(currentTime: number, duration: number): void {
    for (const cb of AudioService.progressListeners) {
      cb(currentTime, duration)
    }
  }

  static getState(): AudioState { return AudioService.audioState }
  static getCurrentTime(): number { return AudioService.currentTime }
  static getDuration(): number { return AudioService.duration }
  static getPlaylist(): Song[] { return AudioService.playlist }
  static getCurrentIndex(): number { return AudioService.currentIndex }

  static getCurrentSong(): Song | null {
    if (AudioService.currentIndex >= 0 && AudioService.currentIndex < AudioService.playlist.length) {
      return AudioService.playlist[AudioService.currentIndex]
    }
    return null
  }

  static hasNext(): boolean {
    return AudioService.currentIndex < AudioService.playlist.length - 1
  }

  static hasPrevious(): boolean {
    return AudioService.currentIndex > 0
  }

  // ==================== Playback Control ====================

  static async playSong(song: Song): Promise<void> {
    const cur = AudioService.getCurrentSong()
    // 同一个歌正在加载 → 等完成 (F3)
    if (cur !== null && cur.id === song.id && AudioService.audioState === AudioState.LOADING) {
      return
    }
    // 不同歌但前一个 loadAndPlay 卡死了 → 强释放锁, 允许重新加载
    if (cur === null || cur.id !== song.id) {
      AudioService.isLoading = false
    }
    // 已是当前曲目 → 继续播放
    if (cur !== null && cur.id === song.id) {
      if (AudioService.audioState === AudioState.PLAYING) {
        return
      }
      if (AudioService.audioState === AudioState.PAUSED) {
        await AudioService.play()
        return
      }
    }
    AudioService.playlist = [song]
    AudioService.currentIndex = 0
    await AudioService.loadAndPlay()
  }

  static async setPlaylist(songs: Song[], startIndex: number): Promise<void> {
    const targetIdx = Math.max(0, Math.min(startIndex, songs.length - 1))
    const cur = AudioService.getCurrentSong()
    // 同一个歌正在加载 → 等完成 (F3)
    if (cur !== null && targetIdx < songs.length && songs[targetIdx].id === cur.id
      && AudioService.audioState === AudioState.LOADING) {
      return
    }
    // 不同歌但前一个 loadAndPlay 卡死了 → 强释放锁
    if (cur === null || songs[targetIdx].id !== cur.id) {
      AudioService.isLoading = false
    }
    // 同一歌单 + 同一首歌 → 继续播放
    if (cur !== null && targetIdx < songs.length && songs[targetIdx].id === cur.id) {
      if (AudioService.audioState === AudioState.PLAYING) {
        return
      }
      if (AudioService.audioState === AudioState.PAUSED) {
        await AudioService.play()
        return
      }
    }
    AudioService.playlist = [...songs]
    AudioService.currentIndex = targetIdx
    await AudioService.loadAndPlay()
  }

  static async play(): Promise<void> {
    if (AudioService.avPlayer === null) {
      return
    }
    if (AudioService.audioState === AudioState.PAUSED || AudioService.audioState === AudioState.READY) {
      await AudioService.avPlayer.play()
      AudioService.setState(AudioState.PLAYING)
    }
  }

  static async pause(): Promise<void> {
    if (AudioService.avPlayer === null) {
      return
    }
    if (AudioService.audioState === AudioState.PLAYING) {
      await AudioService.avPlayer.pause()
      AudioService.setState(AudioState.PAUSED)
    }
  }

  static async stop(): Promise<void> {
    if (AudioService.avPlayer !== null) {
      await AudioService.avPlayer.stop()
    }
    AudioService.setState(AudioState.STOPPED)
  }

  static async seekTo(ms: number): Promise<void> {
    if (AudioService.avPlayer === null) {
      return
    }
    const state = AudioService.audioState
    if (state === AudioState.PLAYING || state === AudioState.PAUSED ||
      state === AudioState.READY || state === AudioState.COMPLETED) {
      await AudioService.avPlayer.seek(ms, media.SeekMode.SEEK_CLOSEST)
      AudioService.currentTime = ms
    }
  }

  static async playNext(): Promise<void> {
    // 切歌前先取消当前影子下载, 避免无效 I/O
    AudioCacheService.cancelCurrent()
    if (AudioService.hasNext()) {
      AudioService.currentIndex++
      await AudioService.loadAndPlay()
    } else {
      await AudioService.stop()
    }
  }

  static async playPrevious(): Promise<void> {
    AudioCacheService.cancelCurrent()
    if (AudioService.currentIndex <= 0) {
      await AudioService.seekTo(0)
      return
    }
    AudioService.currentIndex--
    await AudioService.loadAndPlay()
  }

  // ==================== Internal ====================

  private static isLoading: boolean = false

  private static async loadAndPlay(): Promise<void> {
    // 前一个 loadAndPlay 还在跑, 防止并发抢夺 AVPlayer (F2)
    if (AudioService.isLoading) {
      hilog.warn(DOMAIN, TAG, 'loadAndPlay skipped: already in progress')
      return
    }
    AudioService.isLoading = true
    try {
    const song = AudioService.getCurrentSong()
    if (song === null) {
      AudioService.setState(AudioState.ERROR)
      return
    }

    hilog.info(DOMAIN, TAG, 'Loading: %{public}s', song.title)
    AudioService.setState(AudioState.LOADING)

    try {
      // 关闭上一个 fdSrc, 防止文件描述符泄漏 (B4)
      if (AudioService.lastFd >= 0) {
        try { fileIo.closeSync(AudioService.lastFd) } catch (err) {
          // AVPlayer 可能已经内部关闭了, 忽略
        }
        AudioService.lastFd = -1
      }

      if (AudioService.avPlayer !== null) {
        await AudioService.avPlayer.reset()
        // reset() 会清空事件监听, 必须重新注册
        AudioService.bindAVPlayerEvents()
      } else {
        AudioService.avPlayer = await media.createAVPlayer()
        AudioService.bindAVPlayerEvents()
      }

      AudioService.duration = song.duration

      if (song.source === 1 && song.filePath.startsWith('http')) {
        // 在线曲目: 优先本地缓存命中 (二播零延迟), 未命中则 URL 流式 + 影子下载
        const cachedPath = await CacheService.getAudioPath(song.id)
        if (cachedPath.length > 0) {
          hilog.info(DOMAIN, TAG, 'Hit cached audio: %{public}s', cachedPath)
          const cachedFile = fileIo.openSync(cachedPath, fileIo.OpenMode.READ_ONLY)
          AudioService.lastFd = cachedFile.fd
          AudioService.avPlayer.fdSrc = { fd: cachedFile.fd }
          await AudioService.waitForState('initialized')
        } else {
          // 首播: URL 流式 0ms 起播, 同步触发影子下载
          hilog.info(DOMAIN, TAG, 'Streaming URL: %{public}s', song.filePath)
          AudioService.avPlayer.url = song.filePath
          await AudioService.waitForState('initialized')
          AudioService.startShadowDownloadForSong(song)
        }
      } else {
        // 本地播放：fdSrc
        const file = fileIo.openSync(song.filePath)
        AudioService.lastFd = file.fd
        AudioService.avPlayer.fdSrc = { fd: file.fd }
        await AudioService.waitForState('initialized')
      }
      await AudioService.avPlayer.prepare()
      // prepare() 返回后状态回调可能延迟, 等待实际 prepared 通知 (B1)
      await AudioService.waitForState('prepared')

      const rawDur = AudioService.avPlayer.duration
      if (rawDur > 0) {
        AudioService.duration = rawDur
      }
      AudioService.setState(AudioState.READY)
      await AudioService.avPlayer.play()
      AudioService.setState(AudioState.PLAYING)
    } catch (err) {
      const errMsg = (err as Error).message
      hilog.error(DOMAIN, TAG, 'Load failed for %{public}s: %{public}s',
        song.title, errMsg)

      // SignError 是暂时态 (prepare 完成但回调未到), 重试一次 (B7)
      if (errMsg.includes('unsupport play') || errMsg.includes('not prepared')) {
        try {
          await AudioService.avPlayer?.play()
          AudioService.setState(AudioState.PLAYING)
          return
        } catch (err2) {
          hilog.warn(DOMAIN, TAG, 'play retry also failed: %{public}s', (err2 as Error).message)
        }
      }

      AudioService.setState(AudioState.ERROR)
      if (AudioService.hasNext()) {
        AudioService.currentIndex++
        // 递归调用前释放锁, loadAndPlay() 内部会重新获取
        AudioService.isLoading = false
        await AudioService.loadAndPlay()
        return  // 不走到 finally 避免重复设 false (already done)
      }
    }
    } finally {
      AudioService.isLoading = false
    }
  }

  private static bindAVPlayerEvents(): void {
    if (AudioService.avPlayer === null) {
      return
    }
    // 先清除旧监听, 防止 reset() 后累加导致 playNext 重复触发 (B2)
    AudioService.avPlayer.off('stateChange')
    AudioService.avPlayer.off('timeUpdate')
    AudioService.avPlayer.off('durationUpdate')
    AudioService.avPlayer.off('error')

    AudioService.avPlayer.on('stateChange', (state: string) => {
      hilog.info(DOMAIN, TAG, 'AVPlayer state: %{public}s', state)
      switch (state) {
        case 'playing':
          AudioService.setState(AudioState.PLAYING)
          break
        case 'paused':
          AudioService.setState(AudioState.PAUSED)
          break
        case 'completed':
          AudioService.setState(AudioState.COMPLETED)
          AudioService.playNext()
          break
        case 'stopped':
          AudioService.setState(AudioState.STOPPED)
          break
        case 'error':
          hilog.error(DOMAIN, TAG, 'AVPlayer entered error state')
          AudioService.setState(AudioState.ERROR)
          break
      }
    })

    AudioService.avPlayer.on('timeUpdate', (time: number) => {
      let timeMs: number
      if (time > 86400) {
        timeMs = Math.floor(time)
      } else if (AudioService.duration > 0 && time * 1000 <= AudioService.duration + 2000) {
        timeMs = Math.floor(time * 1000)
      } else {
        timeMs = Math.floor(time)
      }
      AudioService.currentTime = timeMs
      if (AudioService.duration <= 0 && AudioService.avPlayer !== null) {
        const rawDur = AudioService.avPlayer.duration
        if (rawDur > 0) {
          AudioService.duration = rawDur
        }
      }
      AudioService.notifyProgressListeners(AudioService.currentTime, AudioService.duration)
    })

    AudioService.avPlayer.on('durationUpdate', (duration: number) => {
      hilog.info(DOMAIN, TAG, 'durationUpdate: %{public}d ms', duration)
      if (duration > 0) {
        AudioService.duration = duration
        AudioService.notifyProgressListeners(AudioService.currentTime, AudioService.duration)
      }
    })

    AudioService.avPlayer.on('error', (err: BusinessError) => {
      hilog.error(DOMAIN, TAG, 'AVPlayer error code=%{public}d: %{public}s', err.code, err.message)
    })
  }

  private static setState(newState: AudioState): void {
    if (AudioService.audioState === newState) {
      return
    }
    AudioService.audioState = newState
    AudioService.notifyStateListeners(newState)
  }

  private static waitForState(targetState: string): Promise<void> {
    return new Promise<void>((resolve, reject) => {
      const player = AudioService.avPlayer
      if (player === null) {
        resolve()
        return
      }
      let resolved = false
      // 30s 超时 — 防止 waitForState 永久挂起导致 isLoading 锁死
      const timer = setTimeout(() => {
        if (!resolved) {
          resolved = true
          reject(new Error(`waitForState timeout waiting for ${targetState}`))
        }
      }, 30000)

      const handler = (state: string) => {
        if (resolved) {
          return
        }
        if (state === targetState) {
          resolved = true
          clearTimeout(timer)
          resolve()
        } else if (state === 'error') {
          resolved = true
          clearTimeout(timer)
          reject(new Error('AVPlayer entered error state'))
        }
      }
      player.on('stateChange', handler)
    })
  }

  static async release(): Promise<void> {
    // 销毁前先取消影子下载, 防止句柄泄漏与半文件残留
    AudioCacheService.cancelCurrent()
    if (AudioService.avPlayer !== null) {
      await AudioService.avPlayer.release()
      AudioService.avPlayer = null
    }
    AudioService.playlist = []
    AudioService.currentIndex = -1
    AudioService.currentTime = 0
    AudioService.duration = 0
    AudioService.setState(AudioState.IDLE)
  }

  /**
   * 触发影子下载: 先查询后端 /meta 获取 fileSize, 再启动 AudioCacheService
   * - 提取 backendId: song.id 形如 'online_5', 去前缀后即后端主键
   * - 失败时安全降级, 不影响当前播放
   */
  private static async startShadowDownloadForSong(song: Song): Promise<void> {
    try {
      const prefix = 'online_'
      let backendId = ''
      if (song.id.startsWith(prefix)) {
        backendId = song.id.substring(prefix.length)
      } else {
        backendId = song.id
      }
      // 查后端 meta 获取文件大小; 失败则传 -1 走连续下载
      let fileSize = -1
      try {
        const resp = await NetworkService.get<SongMetaLike>(`/api/songs/${backendId}/meta`)
        if (resp && resp.code === 200 && resp.data) {
          fileSize = resp.data.fileSize ?? -1
        }
      } catch (err) {
        hilog.warn(DOMAIN, TAG, '查询 /meta 失败, 走连续下载: %{public}s', (err as Error).message)
      }
      AudioCacheService.startShadowDownload(song.id, song.filePath, fileSize)
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'startShadowDownloadForSong 异常: %{public}s', (err as Error).message)
    }
  }
}

interface SongMetaLike {
  fileSize: number
  coverUrl: string
  lyricsUrl: string
  lyricsAvailable: boolean
  durationMs: number
}

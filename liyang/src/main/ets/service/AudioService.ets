import { media } from '@kit.MediaKit'
import { fileIo } from '@kit.CoreFileKit'
import { BusinessError } from '@kit.BasicServicesKit'
import { hilog } from '@kit.PerformanceAnalysisKit'
import { Song } from '../model/Song'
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
 *
 * 取消机制:
 *   loadId 递增表示新请求, 旧 loadAndPlay 在每个 await 后检测
 *   loadId 变化 → 自动退出, 不加锁、不阻塞
 *
 * 自动切歌: AVPlayer.completed → bindAVPlayerEvents → playNext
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

  /** 上一个 fdSrc 文件描述符, 切歌时关闭防止泄漏 */
  private static lastFd: number = -1

  /** 取消令牌: 每次新请求 +1, 旧请求在 await 后比对退出 (R1) */
  private static loadId: number = 0

  static addStateListener(cb: StateCallback): void { AudioService.stateListeners.push(cb) }
  static removeStateListener(cb: StateCallback): void {
    const idx = AudioService.stateListeners.indexOf(cb)
    if (idx >= 0) { AudioService.stateListeners.splice(idx, 1) }
  }
  static addProgressListener(cb: ProgressCallback): void { AudioService.progressListeners.push(cb) }
  static removeProgressListener(cb: ProgressCallback): void {
    const idx = AudioService.progressListeners.indexOf(cb)
    if (idx >= 0) { AudioService.progressListeners.splice(idx, 1) }
  }

  private static notifyStateListeners(state: AudioState): void {
    for (const cb of AudioService.stateListeners) { cb(state) }
  }
  private static notifyProgressListeners(currentTime: number, duration: number): void {
    for (const cb of AudioService.progressListeners) { cb(currentTime, duration) }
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

  static hasNext(): boolean { return AudioService.currentIndex < AudioService.playlist.length - 1 }
  static hasPrevious(): boolean { return AudioService.currentIndex > 0 }

  // ==================== Playback Control ====================

  static async playSong(song: Song): Promise<void> {
    const cur = AudioService.getCurrentSong()
    // 同一个歌正在加载或播放中 → 不做操作 (R8保留)
    if (cur !== null && cur.id === song.id) {
      if (AudioService.audioState === AudioState.LOADING) return
      if (AudioService.audioState === AudioState.PLAYING) return
      if (AudioService.audioState === AudioState.PAUSED) { await AudioService.play(); return }
    }
    // 不同歌 → 取消旧请求 (R2)
    AudioService.loadId++
    AudioService.playlist = [song]
    AudioService.currentIndex = 0
    await AudioService.loadAndPlay(AudioService.loadId)
  }

  static async setPlaylist(songs: Song[], startIndex: number): Promise<void> {
    const targetIdx = Math.max(0, Math.min(startIndex, songs.length - 1))
    const cur = AudioService.getCurrentSong()
    // 同一个歌正在加载或播放中 → 保留 (R8)
    if (cur !== null && targetIdx < songs.length && songs[targetIdx].id === cur.id) {
      if (AudioService.audioState === AudioState.LOADING) return
      if (AudioService.audioState === AudioState.PLAYING) return
      if (AudioService.audioState === AudioState.PAUSED) { await AudioService.play(); return }
    }
    // 不同歌或新歌单 → 取消旧请求 (R2)
    AudioService.loadId++
    AudioService.playlist = [...songs]
    AudioService.currentIndex = targetIdx
    await AudioService.loadAndPlay(AudioService.loadId)
  }

  static async play(): Promise<void> {
    if (AudioService.avPlayer === null) return
    if (AudioService.audioState === AudioState.PAUSED || AudioService.audioState === AudioState.READY) {
      await AudioService.avPlayer.play()
      AudioService.setState(AudioState.PLAYING)
    }
  }

  static async pause(): Promise<void> {
    if (AudioService.avPlayer === null) return
    if (AudioService.audioState === AudioState.PLAYING) {
      await AudioService.avPlayer.pause()
      AudioService.setState(AudioState.PAUSED)
    }
  }

  static async stop(): Promise<void> {
    if (AudioService.avPlayer !== null) { await AudioService.avPlayer.stop() }
    AudioService.setState(AudioState.STOPPED)
  }

  static async seekTo(ms: number): Promise<void> {
    if (AudioService.avPlayer === null) return
    const state = AudioService.audioState
    if (state === AudioState.PLAYING || state === AudioState.PAUSED ||
      state === AudioState.READY || state === AudioState.COMPLETED) {
      await AudioService.avPlayer.seek(ms, media.SeekMode.SEEK_CLOSEST)
      AudioService.currentTime = ms
    }
  }

  /** 下一曲: 取消影子下载 + 递增 loadId 取消旧加载 (R2) */
  static async playNext(): Promise<void> {
    AudioCacheService.cancelCurrent()
    if (AudioService.hasNext()) {
      AudioService.loadId++
      AudioService.currentIndex++
      await AudioService.loadAndPlay(AudioService.loadId)
    } else {
      await AudioService.stop()
    }
  }

  /** 上一曲: 取消影子下载 + 递增 loadId (R2) */
  static async playPrevious(): Promise<void> {
    AudioCacheService.cancelCurrent()
    if (AudioService.currentIndex <= 0) { await AudioService.seekTo(0); return }
    AudioService.loadId++
    AudioService.currentIndex--
    await AudioService.loadAndPlay(AudioService.loadId)
  }

  // ==================== Internal: loadAndPlay ====================

  /**
   * 完整加载-播放链路 (R3)
   * @param myLoadId 本次请求的取消令牌, 每个 await 后比对
   */
  private static async loadAndPlay(myLoadId: number): Promise<void> {
    const song = AudioService.getCurrentSong()
    if (song === null) { AudioService.setState(AudioState.ERROR); return }

    hilog.info(DOMAIN, TAG, 'Loading: %{public}s [loadId=%{public}d]', song.title, myLoadId)
    AudioService.setState(AudioState.LOADING)

    try {
      // 关闭上一个 fdSrc, 防止泄漏
      if (AudioService.lastFd >= 0) {
        try { fileIo.closeSync(AudioService.lastFd) } catch (_) {}
        AudioService.lastFd = -1
      }

      // reset + 重新注册事件
      if (AudioService.avPlayer !== null) {
        await AudioService.avPlayer.reset()
        if (AudioService.loadId !== myLoadId) return
        AudioService.bindAVPlayerEvents()
      } else {
        AudioService.avPlayer = await media.createAVPlayer()
        if (AudioService.loadId !== myLoadId) return
        AudioService.bindAVPlayerEvents()
      }

      AudioService.duration = song.duration

      // 选择音源: 缓存 fdSrc / URL 流式 + 影子下载 / 本地 fdSrc
      if (song.source === 1 && song.filePath.startsWith('http')) {
        const cachedPath = await CacheService.getAudioPath(song.id)
        if (cachedPath.length > 0) {
          hilog.info(DOMAIN, TAG, 'Hit cached audio: %{public}s', cachedPath)
          const cachedFile = fileIo.openSync(cachedPath, fileIo.OpenMode.READ_ONLY)
          AudioService.lastFd = cachedFile.fd
          AudioService.avPlayer.fdSrc = { fd: cachedFile.fd }
        } else {
          hilog.info(DOMAIN, TAG, 'Streaming URL: %{public}s', song.filePath)
          AudioService.avPlayer.url = song.filePath
        }
      } else {
        const file = fileIo.openSync(song.filePath)
        AudioService.lastFd = file.fd
        AudioService.avPlayer.fdSrc = { fd: file.fd }
      }

      // 等待 initialized
      await AudioService.waitForState('initialized', myLoadId, 5000)
      if (AudioService.loadId !== myLoadId) return

      // 触发影子下载 (仅在线首播)
      if (song.source === 1 && song.filePath.startsWith('http')) {
        const cachedPath = await CacheService.getAudioPath(song.id)
        if (cachedPath.length === 0) {
          AudioService.startShadowDownloadForSong(song)
        }
      }

      // prepare + 等待 prepared 回调
      await AudioService.avPlayer.prepare()
      await AudioService.waitForState('prepared', myLoadId, 5000)
      if (AudioService.loadId !== myLoadId) return

      const rawDur = AudioService.avPlayer.duration
      if (rawDur > 0) { AudioService.duration = rawDur }
      AudioService.setState(AudioState.READY)

      await AudioService.avPlayer.play()
      AudioService.setState(AudioState.PLAYING)
    } catch (err) {
      // 被取消的请求不作错误处理
      if (AudioService.loadId !== myLoadId) return
      hilog.error(DOMAIN, TAG, 'Load failed: %{public}s', (err as Error).message)
      AudioService.setState(AudioState.ERROR)
    }
    // 不需要 finally 释放 isLoading — 已用 loadId 取代
  }

  // ==================== AVPlayer Events ====================

  private static bindAVPlayerEvents(): void {
    if (AudioService.avPlayer === null) return
    // 先清除旧监听, 防止 reset() 后累加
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
          hilog.error(DOMAIN, TAG, 'AVPlayer error state')
          AudioService.setState(AudioState.ERROR)
          break
      }
    })

    AudioService.avPlayer.on('timeUpdate', (time: number) => {
      let timeMs: number
      if (time > 86400) { timeMs = Math.floor(time) }
      else if (AudioService.duration > 0 && time * 1000 <= AudioService.duration + 2000) { timeMs = Math.floor(time * 1000) }
      else { timeMs = Math.floor(time) }
      AudioService.currentTime = timeMs
      if (AudioService.duration <= 0 && AudioService.avPlayer !== null) {
        const rawDur = AudioService.avPlayer.duration
        if (rawDur > 0) { AudioService.duration = rawDur }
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
    if (AudioService.audioState === newState) return
    AudioService.audioState = newState
    AudioService.notifyStateListeners(newState)
  }

  // ==================== waitForState ====================

  /**
   * 等待 AVPlayer 进入指定状态 (R4)
   * @param target  期望状态 ('initialized' / 'prepared')
   * @param loadId  loadAndPlay 的取消令牌
   * @param timeoutMs 超时 ms
   *   - 达到 target → resolve
   *   - AVPlayer error → reject
   *   - loadId 变化 → 静默返回 (请求已取消)
   *   - 超时 → reject
   */
  private static waitForState(target: string, loadId: number, timeoutMs: number): Promise<void> {
    return new Promise<void>((resolve, reject) => {
      const player = AudioService.avPlayer
      if (player === null) { resolve(); return }
      let done = false

      const timer = setTimeout(() => {
        if (!done) { done = true; reject(new Error(`timeout waiting for ${target}`)) }
      }, timeoutMs)

      const handler = (state: string) => {
        if (done) return
        // 加载已被取消 → 静默退出
        if (AudioService.loadId !== loadId) { done = true; clearTimeout(timer); return }
        if (state === target) { done = true; clearTimeout(timer); resolve() }
        else if (state === 'error') { done = true; clearTimeout(timer); reject(new Error('AVPlayer entered error state')) }
      }
      player.on('stateChange', handler)
    })
  }

  // ==================== release ====================

  static async release(): Promise<void> {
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

  // ==================== shadow download ====================

  private static async startShadowDownloadForSong(song: Song): Promise<void> {
    try {
      const prefix = 'online_'
      let backendId = ''
      if (song.id.startsWith(prefix)) { backendId = song.id.substring(prefix.length) }
      else { backendId = song.id }
      let fileSize = -1
      try {
        const resp = await NetworkService.get<SongMetaLike>(`/api/songs/${backendId}/meta`)
        if (resp && resp.code === 200 && resp.data) { fileSize = resp.data.fileSize ?? -1 }
      } catch (_) { /* 降级 */ }
      AudioCacheService.startShadowDownload(song.id, song.filePath, fileSize)
    } catch (_) { /* 背压, 不影响播放 */ }
  }
}

interface SongMetaLike {
  fileSize: number
  coverUrl: string
  lyricsUrl: string
  lyricsAvailable: boolean
  durationMs: number
}
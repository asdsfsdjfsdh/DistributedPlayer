import { media } from '@kit.MediaKit'
import { fileIo } from '@kit.CoreFileKit'
import { BusinessError } from '@kit.BasicServicesKit'
import { hilog } from '@kit.PerformanceAnalysisKit'
import { Song } from '../model/Song'
import { CacheService } from './CacheService'
import { AudioCacheService } from './AudioCacheService'
import { NetworkService } from './NetworkService'
import { MediaSessionService, MediaControlCommand } from './MediaSessionService'
import { PlaybackStateService } from './PlaybackStateService'
import { PlaybackSnapshot } from '../model/PlaybackSession'
import { deviceInfo } from '@kit.BasicServicesKit'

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
  /** 播放倍速（1.0 = 正常速度），切歌后保持 */
  private static playbackSpeed: number = 1.0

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
  static getSpeed(): number { return AudioService.playbackSpeed }

  /** 数值倍速 → AVPlayer 枚举 */
  private static mapSpeed(speed: number): media.PlaybackSpeed {
    if (speed <= 0.5) return media.PlaybackSpeed.SPEED_FORWARD_0_50_X
    if (speed <= 0.75) return media.PlaybackSpeed.SPEED_FORWARD_0_75_X
    if (speed <= 1.0) return media.PlaybackSpeed.SPEED_FORWARD_1_00_X
    if (speed <= 1.25) return media.PlaybackSpeed.SPEED_FORWARD_1_25_X
    if (speed <= 1.5) return media.PlaybackSpeed.SPEED_FORWARD_1_50_X
    return media.PlaybackSpeed.SPEED_FORWARD_2_00_X
  }

  /** 设置播放倍速，保存并在可播放态时立即生效 */
  static setSpeed(speed: number): void {
    AudioService.playbackSpeed = speed
    AudioService.applySpeed()
  }

  /** 将当前倍速应用到 AVPlayer（仅在可用状态下） */
  private static applySpeed(): void {
    if (AudioService.avPlayer === null) return
    const state = AudioService.audioState
    if (state === AudioState.PLAYING || state === AudioState.PAUSED ||
        state === AudioState.READY || state === AudioState.COMPLETED) {
      try {
        AudioService.avPlayer.setSpeed(AudioService.mapSpeed(AudioService.playbackSpeed))
      } catch (err) {
        hilog.warn(DOMAIN, TAG, 'setSpeed failed: %{public}s', (err as Error).message)
      }
    }
  }

  /** 生成当前播放状态快照，供跨设备同步使用 */
  static getPlaybackSnapshot(): PlaybackSnapshot | null {
    const cur = AudioService.getCurrentSong()
    if (cur === null) {
      // 无歌曲时仍然上报 IDLE 状态以清除远端记录
      return {
        songId: 0,
        playlistJson: '[]',
        currentIndex: 0,
        position: 0,
        playState: 'IDLE',
        deviceName: AudioService.getDeviceName()
      }
    }

    // 仅在线歌曲参与同步
    const prefix = 'online_'
    if (!cur.id.startsWith(prefix)) return null

    const backendSongId = parseInt(cur.id.substring(prefix.length))
    if (isNaN(backendSongId) || backendSongId <= 0) return null

    const playlistIds: number[] = []
    for (const s of AudioService.playlist) {
      if (s.id.startsWith(prefix)) {
        const bid = parseInt(s.id.substring(prefix.length))
        if (!isNaN(bid) && bid > 0) playlistIds.push(bid)
      }
    }

    let playStateStr = 'IDLE'
    switch (AudioService.audioState) {
      case AudioState.PLAYING: playStateStr = 'PLAYING'; break
      case AudioState.PAUSED: case AudioState.READY: playStateStr = 'PAUSED'; break
      default: playStateStr = 'IDLE'; break
    }

    return {
      songId: backendSongId,
      playlistJson: JSON.stringify(playlistIds),
      currentIndex: AudioService.currentIndex,
      position: AudioService.currentTime,
      playState: playStateStr,
      deviceName: AudioService.getDeviceName()
    }
  }

  private static getDeviceName(): string {
    try {
      const model = deviceInfo.productModel
      if (typeof model === 'string' && model.length > 0) return model
    } catch (_) {}
    return 'HarmonyOS Device'
  }

  static getCurrentSong(): Song | null {
    if (AudioService.currentIndex >= 0 && AudioService.currentIndex < AudioService.playlist.length) {
      return AudioService.playlist[AudioService.currentIndex]
    }
    return null
  }

  static hasNext(): boolean { return AudioService.currentIndex < AudioService.playlist.length - 1 }
  static hasPrevious(): boolean { return AudioService.currentIndex > 0 }

  static initMediaSession(): void {
    MediaSessionService.setControlHandler((command: MediaControlCommand, seekPos?: number) => {
      switch (command) {
        case MediaControlCommand.PLAY: AudioService.play(); break
        case MediaControlCommand.PAUSE: AudioService.pause(); break
        case MediaControlCommand.PLAY_NEXT: AudioService.playNext(); break
        case MediaControlCommand.PLAY_PREVIOUS: AudioService.playPrevious(); break
        case MediaControlCommand.SEEK: if (seekPos !== undefined) AudioService.seekTo(seekPos); break
      }
    })
    PlaybackStateService.init()
  }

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

  /** 跳到指定索引播放 */
  static async skipTo(index: number): Promise<void> {
    if (index < 0 || index >= AudioService.playlist.length) return
    AudioCacheService.cancelCurrent()
    AudioService.loadId++
    AudioService.currentIndex = index
    await AudioService.loadAndPlay(AudioService.loadId)
  }

  /** 从队列删除歌曲；删除当前播放的则自动切下一首或停止 */
  static removeAtIndex(index: number): void {
    if (index < 0 || index >= AudioService.playlist.length) return
    const oldCurrent = AudioService.currentIndex
    if (index < oldCurrent) {
      AudioService.currentIndex--
    }
    AudioService.playlist.splice(index, 1)
    if (AudioService.playlist.length === 0) {
      AudioService.currentIndex = -1
      AudioService.stop()
      return
    }
    if (index === oldCurrent) {
      if (AudioService.currentIndex >= AudioService.playlist.length) {
        AudioService.currentIndex = AudioService.playlist.length - 1
      }
      AudioService.skipTo(AudioService.currentIndex)
    }
    // index < oldCurrent: currentIndex 已在上方自减, 指针自动跟随移位
    // index > oldCurrent: 删除在游标后方, 游标无需调整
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

      // 注册监听再设源, 防止 initialized 事件竞态
      const initPromise = AudioService.waitForState('initialized', myLoadId, 5000)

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

      await initPromise
      if (AudioService.loadId !== myLoadId) return

      // 触发影子下载 (仅在线首播)
      if (song.source === 1 && song.filePath.startsWith('http')) {
        const cachedPath = await CacheService.getAudioPath(song.id)
        if (cachedPath.length === 0) {
          AudioService.startShadowDownloadForSong(song)
        }
      }

      // 注册 prepared 监听再调 prepare, 防止 prepared 事件竞态
      const preparedPromise = AudioService.waitForState('prepared', myLoadId, 5000)
      await AudioService.avPlayer.prepare()
      if (AudioService.loadId !== myLoadId) return

      await preparedPromise
      if (AudioService.loadId !== myLoadId) return

      const rawDur = AudioService.avPlayer.duration
      if (rawDur > 0) { AudioService.duration = rawDur }
      AudioService.setState(AudioState.READY)

      await AudioService.avPlayer.play()
      AudioService.setState(AudioState.PLAYING)
      // 切歌后保持用户选择的倍速
      if (AudioService.playbackSpeed !== 1.0) {
        AudioService.applySpeed()
      }
      const ps = AudioService.getCurrentSong()
      if (ps !== null) {
        ps.playCount++
        AudioService.recordPlayHistory(ps)
        MediaSessionService.updateMetadata(ps.title, ps.artist, ps.coverUrl, AudioService.duration)
        MediaSessionService.updateQueueInfo()
      }
    } catch (err) {
      // 被取消的请求不作错误处理
      if (AudioService.loadId !== myLoadId) return
      hilog.error(DOMAIN, TAG, 'Load failed: %{public}s', (err as Error).message)
      AudioService.setState(AudioState.ERROR)
    }
    // 不需要 finally 释放 isLoading — 已用 loadId 取代
  }

  // ==================== AVPlayer Events ====================

  private static stateWaitResolve: (() => void) | null = null
  private static stateWaitReject: ((e: Error) => void) | null = null
  private static stateWaitTarget: string = ''
  private static stateWaitTimer: number = -1

  private static bindAVPlayerEvents(): void {
    if (AudioService.avPlayer === null) return
    AudioService.avPlayer.off('stateChange')
    AudioService.avPlayer.off('timeUpdate')
    AudioService.avPlayer.off('durationUpdate')
    AudioService.avPlayer.off('error')

    AudioService.avPlayer.on('stateChange', (state: string) => {
      hilog.info(DOMAIN, TAG, 'AVPlayer state: %{public}s', state)

      // waitForState — 唯一入口，不额外注册 listener
      if (AudioService.stateWaitResolve !== null) {
        if (AudioService.loadId !== AudioService.stateWaitLoadId) {
          AudioService.clearWaitState()
          return
        }
        if (state === AudioService.stateWaitTarget) {
          const resolveFn = AudioService.stateWaitResolve
          AudioService.clearWaitState()
          resolveFn?.()
          return
        }
        if (state === 'error') {
          const rejectFn = AudioService.stateWaitReject
          AudioService.clearWaitState()
          if (rejectFn !== null) {
            rejectFn(new Error('AVPlayer entered error state'))
          }
          return
        }
      }

      switch (state) {
        case 'playing':
          AudioService.setState(AudioState.PLAYING)
          break
        case 'paused':
          AudioService.setState(AudioState.PAUSED)
          break
        case 'completed':
          hilog.info(DOMAIN, TAG, 'AVPlayer completed, playlist len=%{public}d idx=%{public}d',
            AudioService.playlist.length, AudioService.currentIndex)
          AudioService.setState(AudioState.COMPLETED)
          AudioService.playNext().catch((err: Error) => {
            hilog.error(DOMAIN, TAG, 'playNext error: %{public}s', err.message)
          })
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
      if (AudioService.duration > 0 && time * 1000 <= AudioService.duration + 2000) {
        // time 为秒 → 转换为毫秒
        timeMs = Math.floor(time * 1000)
      } else {
        // time 已是毫秒（HarmonyOS SDK 标准）
        timeMs = Math.floor(time)
      }
      timeMs = Math.max(0, Math.min(timeMs, AudioService.duration))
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
    MediaSessionService.updatePlaybackState(newState, AudioService.currentTime, 1.0)
  }

  // ==================== waitForState (不注册独立 listener) ====================

  private static stateWaitLoadId: number = 0

  private static clearWaitState(): void {
    if (AudioService.stateWaitTimer >= 0) {
      clearTimeout(AudioService.stateWaitTimer)
      AudioService.stateWaitTimer = -1
    }
    AudioService.stateWaitResolve = null
    AudioService.stateWaitReject = null
    AudioService.stateWaitTarget = ''
  }

  private static waitForState(target: string, loadId: number, timeoutMs: number): Promise<void> {
    return new Promise<void>((resolve, reject) => {
      AudioService.clearWaitState()
      AudioService.stateWaitTarget = target
      AudioService.stateWaitLoadId = loadId
      AudioService.stateWaitResolve = resolve
      AudioService.stateWaitReject = reject

      // 可能已经在该状态 (e.g. prepare 竞态)
      if (AudioService.avPlayer !== null) {
        try {
          const curState = AudioService.avPlayer.state
          if (curState === target) {
            AudioService.clearWaitState()
            resolve()
            return
          }
        } catch (_) {}
      }

      AudioService.stateWaitTimer = setTimeout(() => {
        const rejectFn = AudioService.stateWaitReject
        AudioService.clearWaitState()
        if (rejectFn !== null) {
          rejectFn(new Error(`timeout waiting for ${target}`))
        }
      }, timeoutMs)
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

  /**
   * 上报播放历史 — fire-and-forget, 不阻塞播放, 失败吞错
   * 仅在线曲目 (online_xxx) 且已登录时上报
   */
  private static async recordPlayHistory(song: Song): Promise<void> {
    try {
      const prefix = 'online_'
      if (!song.id.startsWith(prefix)) return
      const backendId = parseInt(song.id.substring(prefix.length))
      if (isNaN(backendId) || backendId <= 0) return
      if (NetworkService.getToken().length === 0) return
      NetworkService.recordHistory(backendId, 0).catch((err: Error) => {
        hilog.warn(DOMAIN, TAG, 'recordPlayHistory failed: %{public}s', err.message)
      })
    } catch (_) { /* 背压, 不影响播放 */ }
  }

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
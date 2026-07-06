import { media } from '@kit.MediaKit'
import { fileIo } from '@kit.CoreFileKit'
import { BusinessError } from '@kit.BasicServicesKit'
import { hilog } from '@kit.PerformanceAnalysisKit'
import { Song } from '../model/Song'
import { AppConfig } from '../common/AppConfig'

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
    AudioService.playlist = [song]
    AudioService.currentIndex = 0
    await AudioService.loadAndPlay()
  }

  static async setPlaylist(songs: Song[], startIndex: number): Promise<void> {
    AudioService.playlist = [...songs]
    AudioService.currentIndex = Math.max(0, Math.min(startIndex, songs.length - 1))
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
    if (AudioService.hasNext()) {
      AudioService.currentIndex++
      await AudioService.loadAndPlay()
    } else {
      await AudioService.stop()
    }
  }

  static async playPrevious(): Promise<void> {
    if (AudioService.currentIndex <= 0) {
      await AudioService.seekTo(0)
      return
    }
    AudioService.currentIndex--
    await AudioService.loadAndPlay()
  }

  // ==================== Internal ====================

  private static async loadAndPlay(): Promise<void> {
    const song = AudioService.getCurrentSong()
    if (song === null) {
      AudioService.setState(AudioState.ERROR)
      return
    }

    hilog.info(DOMAIN, TAG, 'Loading: %{public}s', song.title)
    AudioService.setState(AudioState.LOADING)

    try {
      if (AudioService.avPlayer !== null) {
        await AudioService.avPlayer.reset()
      } else {
        AudioService.avPlayer = await media.createAVPlayer()
        AudioService.bindAVPlayerEvents()
      }

      AudioService.duration = song.duration

      if (song.source === 1 && song.filePath.startsWith('http')) {
        // 在线播放：URL 流式
        hilog.info(DOMAIN, TAG, 'Streaming URL: %{public}s', song.filePath)
        AudioService.avPlayer.url = song.filePath
        await AudioService.waitForState('initialized')
      } else {
        // 本地播放：fdSrc
        const file = fileIo.openSync(song.filePath)
        AudioService.avPlayer.fdSrc = { fd: file.fd }
        await AudioService.waitForState('initialized')
      }
      await AudioService.avPlayer.prepare()

      const rawDur = AudioService.avPlayer.duration
      if (rawDur > 0) {
        AudioService.duration = rawDur
      }
      AudioService.setState(AudioState.READY)
      await AudioService.avPlayer.play()
      AudioService.setState(AudioState.PLAYING)
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'Load failed for %{public}s: %{public}s',
        song.title, (err as Error).message)
      AudioService.setState(AudioState.ERROR)
      if (AudioService.hasNext()) {
        AudioService.currentIndex++
        await AudioService.loadAndPlay()
      }
    }
  }

  private static bindAVPlayerEvents(): void {
    if (AudioService.avPlayer === null) {
      return
    }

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
    return new Promise<void>((resolve, _) => {
      const player = AudioService.avPlayer
      if (player === null) {
        resolve()
        return
      }
      const handler = (state: string) => {
        if (state === targetState) {
          player.off('stateChange', handler)
          resolve()
        }
      }
      player.on('stateChange', handler)
    })
  }

  static async release(): Promise<void> {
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
}

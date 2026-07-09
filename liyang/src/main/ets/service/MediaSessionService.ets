/**
 * MediaSessionService — 后台媒体会话服务
 *
 * 创建并管理 AVSession 实例，负责：
 * - 系统控制中心/锁屏的歌曲信息显示（歌名、歌手、封面、时长）
 * - 响应系统控制指令（播放/暂停/上下曲/进度拖动）
 * - 与 AudioService 状态同步（metadata + playbackState）
 * - 配合 backgroundModes: audioPlayback 实现后台音频播放
 */
import { avSession } from '@kit.AVSessionKit'
import { common } from '@kit.AbilityKit'
import { image } from '@kit.ImageKit'
import { hilog } from '@kit.PerformanceAnalysisKit'
import { fileIo } from '@kit.CoreFileKit'
import { AudioService, AudioState } from './AudioService'
import { ImageCacheService } from './ImageCacheService'

const DOMAIN = 0x0013
const TAG = 'MediaSessionService'

export enum MediaControlCommand {
  PLAY = 0,
  PAUSE = 1,
  PLAY_NEXT = 2,
  PLAY_PREVIOUS = 3,
  SEEK = 4,
}

type ControlCallback = (command: MediaControlCommand, seekPos?: number) => void

export class MediaSessionService {
  private static session: avSession.AVSession | null = null
  private static active: boolean = false
  private static controlHandler: ControlCallback | null = null

  /**
   * 创建并激活 AVSession
   * 需在 Ability 的 onCreate 阶段调用，传入 UIAbilityContext
   */
  static async create(context: common.UIAbilityContext): Promise<void> {
    if (MediaSessionService.session !== null) return
    try {
      MediaSessionService.session = await avSession.createAVSession(context, '鸿蒙悦音', 'audio')
      MediaSessionService.setupControlHandlers()
      await MediaSessionService.session.activate()
      MediaSessionService.active = true
      hilog.info(DOMAIN, TAG, 'AVSession created and activated')
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'create AVSession failed: %{public}s', (err as Error).message)
    }
  }

  static setControlHandler(handler: ControlCallback): void {
    MediaSessionService.controlHandler = handler
  }

  private static setupControlHandlers(): void {
    const session = MediaSessionService.session
    if (!session) return

    try {
      session.on('play', () => {
        hilog.info(DOMAIN, TAG, 'AVSession: play')
        MediaSessionService.controlHandler?.(MediaControlCommand.PLAY)
      })
      session.on('pause', () => {
        hilog.info(DOMAIN, TAG, 'AVSession: pause')
        MediaSessionService.controlHandler?.(MediaControlCommand.PAUSE)
      })
      session.on('stop', () => {
        hilog.info(DOMAIN, TAG, 'AVSession: stop')
        MediaSessionService.controlHandler?.(MediaControlCommand.PAUSE)
      })
      session.on('playNext', () => {
        hilog.info(DOMAIN, TAG, 'AVSession: playNext')
        MediaSessionService.controlHandler?.(MediaControlCommand.PLAY_NEXT)
      })
      session.on('playPrevious', () => {
        hilog.info(DOMAIN, TAG, 'AVSession: playPrevious')
        MediaSessionService.controlHandler?.(MediaControlCommand.PLAY_PREVIOUS)
      })
      session.on('seek', (pos: number) => {
        hilog.info(DOMAIN, TAG, 'AVSession: seek %{public}d', pos)
        MediaSessionService.controlHandler?.(MediaControlCommand.SEEK, pos)
      })
    } catch (error) {
      // TODO: Implement error handling.
    }

  }

  /**
   * 更新媒体信息 — 歌名/歌手/封面/时长
   * 在 AudioService 状态变化时调用
   */
  static async updateMetadata(title: string, artist: string, coverUrl: string, duration: number): Promise<void> {
    if (!MediaSessionService.session || !MediaSessionService.active) return
    try {
      const metadata: avSession.AVMetadata = {
        assetId: '0',
        title: title || '未知歌曲',
        artist: artist || '未知歌手',
        duration: Math.max(0, duration),
        skipIntervals: avSession.SkipIntervals.SECONDS_10,
      }
      if (coverUrl.length > 0) {
        const cachedPath = await ImageCacheService.load(coverUrl)
        if (cachedPath.length > 0) {
          metadata.mediaImage = await MediaSessionService.loadCoverPixelMap(cachedPath)
        }
      }
      await MediaSessionService.session.setAVMetadata(metadata)
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'updateMetadata failed: %{public}s', (err as Error).message)
    }
  }

  private static async loadCoverPixelMap(filePath: string): Promise<image.PixelMap | undefined> {
    try {
      const imgSource = image.createImageSource(filePath)
      const opts: image.DecodingOptions = {
        desiredSize: { width: 512, height: 512 }
      }
      const pixelMap = await imgSource.createPixelMap(opts)
      imgSource.release()
      return pixelMap
    } catch (e) {
      hilog.warn(DOMAIN, TAG, 'loadCoverPixelMap failed')
      return undefined
    }
  }

  /**
   * 更新播放状态 — 播放/暂停/缓冲及当前进度
   * 在 AudioService 状态或进度变化时调用
   */
  static async updatePlaybackState(state: AudioState, position: number, speed: number): Promise<void> {
    if (!MediaSessionService.session || !MediaSessionService.active) return
    try {
      let avState: avSession.PlaybackState
      switch (state) {
        case AudioState.PLAYING:
          avState = avSession.PlaybackState.PLAYBACK_STATE_PLAY
          break
        case AudioState.PAUSED:
        case AudioState.READY:
        case AudioState.COMPLETED:
          avState = avSession.PlaybackState.PLAYBACK_STATE_PAUSE
          break
        case AudioState.LOADING:
          avState = avSession.PlaybackState.PLAYBACK_STATE_BUFFERING
          break
        case AudioState.STOPPED:
        case AudioState.IDLE:
        case AudioState.ERROR:
        default:
          avState = avSession.PlaybackState.PLAYBACK_STATE_STOP
          break
      }
      const playbackInfo: avSession.AVPlaybackState = {
        state: avState,
        position: {
          elapsedTime: Math.max(0, Math.floor(position)),
          updateTime: Date.now(),
        },
        speed: speed || 1.0,
      }
      await MediaSessionService.session.setAVPlaybackState(playbackInfo)
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'updatePlaybackState failed: %{public}s', (err as Error).message)
    }
  }

  /**
   * 响应前台应用切歌 — 更新控制面板的队列信息
   */
  static async updateQueueInfo(): Promise<void> {
    if (!MediaSessionService.session || !MediaSessionService.active) return
    const playlist = AudioService.getPlaylist()
    const currentIndex = AudioService.getCurrentIndex()
    try {
      const items: avSession.AVQueueItem[] = []
      playlist.forEach((song, index) => {
        const desc: avSession.AVMediaDescription = {
          assetId: `${index}`,
          title: song.title,
          subtitle: song.artist,
        }
        const item: avSession.AVQueueItem = {
          itemId: index,
          description: desc,
        }
        items.push(item)
      })
      await MediaSessionService.session.setAVQueueItems(items)
      await MediaSessionService.session.setAVQueueTitle('播放队列')
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'updateQueueInfo failed')
    }
  }

  static isActive(): boolean {
    return MediaSessionService.active
  }

  /**
   * 销毁 AVSession（App 退出时调用）
   */
  static async destroy(): Promise<void> {
    try {
      if (MediaSessionService.session) {
        await MediaSessionService.session.deactivate()
        await MediaSessionService.session.destroy()
      }
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'destroy AVSession failed')
    } finally {
      MediaSessionService.session = null
      MediaSessionService.active = false
      MediaSessionService.controlHandler = null
    }
  }
}

import { AudioService, AudioState } from './AudioService'
import { NetworkService } from './NetworkService'
import { PlaybackSession, PlaybackSnapshot } from '../model/PlaybackSession'
import { AuthService } from './AuthService'
import { DatabaseService } from './DatabaseService'
import { Song } from '../model/Song'
import { hilog } from '@kit.PerformanceAnalysisKit'

const DOMAIN = 0x0014
const TAG = 'PlaybackStateService'
const REPORT_INTERVAL_MS = 15000

export class PlaybackStateService {
  private static reportTimer: number = -1
  private static stateHandler: ((state: AudioState) => void) | null = null
  private static progressHandler: ((t: number, d: number) => void) | null = null
  private static initialized: boolean = false

  static init(): void {
    if (PlaybackStateService.initialized) return
    PlaybackStateService.initialized = true

    PlaybackStateService.stateHandler = (state: AudioState) => {
      PlaybackStateService.onAudioStateChange(state)
    }
    AudioService.addStateListener(PlaybackStateService.stateHandler)

    PlaybackStateService.progressHandler = (_t: number, _d: number) => {
      // progress 上报由定时器驱动, 此处仅占位
    }
    AudioService.addProgressListener(PlaybackStateService.progressHandler)

    hilog.info(DOMAIN, TAG, 'PlaybackStateService initialized')
  }

  static destroy(): void {
    if (PlaybackStateService.stateHandler) {
      AudioService.removeStateListener(PlaybackStateService.stateHandler)
      PlaybackStateService.stateHandler = null
    }
    if (PlaybackStateService.progressHandler) {
      AudioService.removeProgressListener(PlaybackStateService.progressHandler)
      PlaybackStateService.progressHandler = null
    }
    PlaybackStateService.stopReportTimer()
    PlaybackStateService.initialized = false
  }

  private static onAudioStateChange(state: AudioState): void {
    if (NetworkService.getToken().length === 0) return

    switch (state) {
      case AudioState.PLAYING:
        PlaybackStateService.reportNow()
        PlaybackStateService.startReportTimer()
        break
      case AudioState.PAUSED:
        PlaybackStateService.reportNow()
        PlaybackStateService.stopReportTimer()
        break
      case AudioState.STOPPED:
      case AudioState.IDLE:
        PlaybackStateService.reportNow()
        PlaybackStateService.stopReportTimer()
        break
    }
  }

  private static startReportTimer(): void {
    PlaybackStateService.stopReportTimer()
    PlaybackStateService.reportTimer = setInterval(() => {
      PlaybackStateService.reportNow()
    }, REPORT_INTERVAL_MS)
  }

  private static stopReportTimer(): void {
    if (PlaybackStateService.reportTimer !== -1) {
      clearInterval(PlaybackStateService.reportTimer)
      PlaybackStateService.reportTimer = -1
    }
  }

  static async reportNow(): Promise<void> {
    if (NetworkService.getToken().length === 0) return
    const snap = AudioService.getPlaybackSnapshot()
    if (snap === null) return

    try {
      await NetworkService.put<void>('/api/playback/state', {
        'songId': snap.songId,
        'playlistJson': snap.playlistJson,
        'currentIndex': snap.currentIndex,
        'position': snap.position,
        'playState': snap.playState,
        'deviceName': snap.deviceName
      })
    } catch (_) {
      // 静默失败，不影响播放
    }
  }

  static async fetchRemoteState(): Promise<PlaybackSession | null> {
    if (NetworkService.getToken().length === 0) return null
    try {
      const resp = await NetworkService.get<Record<string, Object>>('/api/playback/state')
      if (resp.code === 200 && resp.data) {
        return PlaybackSession.fromResponse(resp.data)
      }
    } catch (_) {
      // 静默失败
    }
    return null
  }

  /**
   * 应用远端播放状态到本地 AudioService
   * @returns 成功应用返回 true，否则 false
   */
  static async applyRemoteState(session: PlaybackSession): Promise<boolean> {
    const songIds = session.getPlaylistSongIds()
    if (songIds.length === 0 && session.songId <= 0) return false

    // 以当前歌曲为主构建歌单
    let playlistIds: number[] = []
    if (songIds.length > 0) {
      playlistIds = songIds
    } else {
      playlistIds = [session.songId]
    }

    // 从本地数据库查找缓存的歌曲
    const songs: Song[] = []
    for (const backendId of playlistIds) {
      const localId = `online_${backendId}`
      const cached = await DatabaseService.getSongById(localId)
      if (cached !== null) {
        songs.push(cached)
      } else {
        // 本地没有缓存，尝试从后端获取歌曲详情来补充
        try {
          const resp = await NetworkService.get<Record<string, Object>>(`/api/songs/${backendId}`)
          if (resp.code === 200 && resp.data) {
            const s = Song.create({
              id: `online_${backendId}`,
              title: (resp.data['title'] as string) ?? '未知歌曲',
              artist: (resp.data['artist'] as string) ?? '未知歌手',
              album: (resp.data['album'] as string) ?? '',
              duration: (resp.data['duration'] as number) ?? 0,
              filePath: (resp.data['playUrl'] as string) ?? '',
              coverUrl: (resp.data['coverUrl'] as string) ?? '',
              source: 1,
              lyricsUrl: '',
              scanTime: 0,
              playCount: 0
            })
            songs.push(s)
          }
        } catch (_) {
          // 跳过无法加载的歌曲
        }
      }
    }

    if (songs.length === 0) return false

    // 播放中不强制同步，仅更新歌单
    const curState = AudioService.getState()
    if (curState === AudioState.PLAYING) {
      return false
    }

    const targetIndex = Math.max(0, Math.min(session.currentIndex, songs.length - 1))
    await AudioService.setPlaylist(songs, targetIndex)
    // seek 到记录的位置
    setTimeout(() => {
      AudioService.seekTo(session.position)
    }, 500)

    return true
  }
}

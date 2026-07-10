import { AudioService, AudioState } from './AudioService'
import { NetworkService } from './NetworkService'
import { PlaybackSession } from '../model/PlaybackSession'
import { DatabaseService } from './DatabaseService'
import { Song } from '../model/Song'
import { hilog } from '@kit.PerformanceAnalysisKit'
import { AppStorage } from '@kit.ArkUI'

const DOMAIN = 0x0014
const TAG = 'PlaybackStateService'
const REPORT_INTERVAL_MS = 15000
const POLL_INTERVAL_MS = 10000
const MAX_REPORT_FAILURES = 5

interface PlaybackStateResp {
  songId: number
  playlistJson: string
  currentIndex: number
  position: number
  playState: string
  deviceName: string
  updatedAt: string
}

interface SongDetailResp {
  id: number
  title: string
  artist: string
  album: string
  duration: number
  coverUrl: string
  playUrl: string
}

export class PlaybackStateService {
  private static reportTimer: number = -1
  private static pollTimer: number = -1
  private static seekTimer: number = -1
  private static stateHandler: ((state: AudioState) => void) | null = null
  private static initialized: boolean = false
  private static consecutiveFailures: number = 0
  private static lastRemoteUpdatedAt: string = ''

  static init(): void {
    if (PlaybackStateService.initialized) return
    PlaybackStateService.initialized = true

    PlaybackStateService.stateHandler = (state: AudioState) => {
      PlaybackStateService.onAudioStateChange(state)
    }
    AudioService.addStateListener(PlaybackStateService.stateHandler)

    PlaybackStateService.startPollTimer()

    hilog.info(DOMAIN, TAG, 'PlaybackStateService initialized')
  }

  static destroy(): void {
    if (PlaybackStateService.stateHandler) {
      AudioService.removeStateListener(PlaybackStateService.stateHandler)
      PlaybackStateService.stateHandler = null
    }
    PlaybackStateService.stopReportTimer()
    PlaybackStateService.stopPollTimer()
    PlaybackStateService.cancelSeekTimer()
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

  private static startPollTimer(): void {
    PlaybackStateService.stopPollTimer()
    if (NetworkService.getToken().length === 0) return
    PlaybackStateService.pollTimer = setInterval(() => {
      PlaybackStateService.pollRemoteState()
    }, POLL_INTERVAL_MS)
  }

  private static stopPollTimer(): void {
    if (PlaybackStateService.pollTimer !== -1) {
      clearInterval(PlaybackStateService.pollTimer)
      PlaybackStateService.pollTimer = -1
    }
  }

  private static async pollRemoteState(): Promise<void> {
    if (NetworkService.getToken().length === 0) return
    try {
      const session = await PlaybackStateService.fetchRemoteState()
      if (session !== null) {
        const key = session.updatedAt
        if (key !== PlaybackStateService.lastRemoteUpdatedAt) {
          PlaybackStateService.lastRemoteUpdatedAt = key
          const trigger = (AppStorage.get<number>('remoteSessionTrigger') ?? 0) + 1
          AppStorage.setOrCreate('remoteSessionTrigger', trigger)
          hilog.info(DOMAIN, TAG, '远端设备播放状态已更新')
        }
      } else {
        if (PlaybackStateService.lastRemoteUpdatedAt !== '') {
          PlaybackStateService.lastRemoteUpdatedAt = ''
          const trigger = (AppStorage.get<number>('remoteSessionTrigger') ?? 0) + 1
          AppStorage.setOrCreate('remoteSessionTrigger', trigger)
        }
      }
    } catch (_) {
    }
  }

  private static cancelSeekTimer(): void {
    if (PlaybackStateService.seekTimer !== -1) {
      clearTimeout(PlaybackStateService.seekTimer)
      PlaybackStateService.seekTimer = -1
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
      PlaybackStateService.consecutiveFailures = 0
    } catch (err) {
      PlaybackStateService.consecutiveFailures++
      hilog.warn(DOMAIN, TAG, 'reportNow failed #%{public}d: %{public}s',
        PlaybackStateService.consecutiveFailures, (err as Error).message)
      if (PlaybackStateService.consecutiveFailures >= MAX_REPORT_FAILURES) {
        PlaybackStateService.stopReportTimer()
        hilog.warn(DOMAIN, TAG, 'Too many report failures, stopped timer')
      }
    }
  }

  static async fetchRemoteState(): Promise<PlaybackSession | null> {
    if (NetworkService.getToken().length === 0) return null
    try {
      const resp = await NetworkService.get<PlaybackStateResp>('/api/playback/state')
      if (resp.code === 200 && resp.data) {
        return PlaybackSession.fromResponse(resp.data)
      }
    } catch (_) {
    }
    return null
  }

  /**
   * 应用远端播放状态到本地 AudioService
   * @returns 'ok' 表示成功，否则返回错误提示文本
   */
  static async applyRemoteState(session: PlaybackSession): Promise<string> {
    const songIds = session.getPlaylistSongIds()
    if (songIds.length === 0 && session.songId <= 0) return '无效的播放记录'

    let playlistIds: number[] = []
    if (songIds.length > 0) {
      playlistIds = songIds
    } else {
      playlistIds = [session.songId]
    }

    // 并发查询本地缓存
    const songs: Song[] = []
    const uncachedIds: number[] = []

    for (const backendId of playlistIds) {
      const localId = `online_${backendId}`
      try {
        const cached = await DatabaseService.getSongById(localId)
        if (cached !== null) {
          songs.push(cached)
        } else {
          uncachedIds.push(backendId)
        }
      } catch (_) {
        uncachedIds.push(backendId)
      }
    }

    // 并发获取未缓存的歌曲详情
    if (uncachedIds.length > 0) {
      const results = await Promise.all(uncachedIds.map(async (backendId: number) => {
        try {
          const resp = await NetworkService.get<SongDetailResp>(`/api/songs/${backendId}`)
          if (resp.code === 200 && resp.data) {
            const d = resp.data
            return Song.create({
              id: `online_${backendId}`,
              title: d.title ?? '未知歌曲',
              artist: d.artist ?? '未知歌手',
              album: d.album ?? '',
              duration: d.duration ?? 0,
              filePath: d.playUrl ?? '',
              coverUrl: d.coverUrl ?? '',
              source: 1,
              lyricsUrl: '',
              scanTime: 0,
              playCount: 0
            })
          }
        } catch (_) {
        }
        return null
      }))
      for (const s of results) {
        if (s !== null) songs.push(s)
      }
    }

    if (songs.length === 0) return '无法加载远端歌曲'

    const curState = AudioService.getState()
    if (curState === AudioState.PLAYING) {
      return '当前正在播放，请暂停后再接续'
    }

    // 按原始歌单顺序排列
    const songMap = new Map<string, Song>()
    for (const s of songs) { songMap.set(s.id, s) }
    const ordered: Song[] = []
    for (const backendId of playlistIds) {
      const s = songMap.get(`online_${backendId}`)
      if (s !== undefined) ordered.push(s)
    }

    const targetIndex = Math.max(0, Math.min(session.currentIndex, ordered.length - 1))
    await AudioService.setPlaylist(ordered, targetIndex)

    PlaybackStateService.cancelSeekTimer()
    PlaybackStateService.seekTimer = setTimeout(() => {
      AudioService.seekTo(session.position)
      PlaybackStateService.seekTimer = -1
    }, 500)

    return 'ok'
  }
}

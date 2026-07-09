import { PlayerBarState } from '../components/MiniPlayerBar'
import { AudioService, AudioState } from '../service/AudioService'
import { DatabaseService } from '../service/DatabaseService'
import { Song } from '../model/Song'
import { PlayHistory } from '../model/PlayHistory'
import { AuthService } from '../service/AuthService'
import { hilog } from '@kit.PerformanceAnalysisKit'

const DOMAIN = 0x0008
const TAG = 'PlayerViewModel'

@Observed
export class PlayerViewModel {
  @Track barState: PlayerBarState = PlayerBarState.EMPTY
  @Track songName: string = ''
  @Track artistName: string = ''
  @Track currentTime: number = 0
  @Track duration: number = 0

  private stateHandler: ((state: AudioState) => void) | null = null
  private progressHandler: ((t: number, d: number) => void) | null = null

  constructor() {
    this.bindAudioCallbacks()
  }

  private bindAudioCallbacks(): void {
    this.stateHandler = (state: AudioState) => {
      this.syncFromAudioState(state)
    }
    this.progressHandler = (t: number, d: number) => {
      this.currentTime = t
      this.duration = d
    }
    AudioService.addStateListener(this.stateHandler)
    AudioService.addProgressListener(this.progressHandler)
  }

  private syncFromAudioState(state: AudioState): void {
    switch (state) {
      case AudioState.IDLE:
      case AudioState.STOPPED:
        this.barState = PlayerBarState.EMPTY
        break
      case AudioState.LOADING:
        this.barState = PlayerBarState.LOADING
        break
      case AudioState.READY:
      case AudioState.PAUSED:
        this.barState = PlayerBarState.PAUSED
        break
      case AudioState.PLAYING:
        this.barState = PlayerBarState.PLAYING
        break
      case AudioState.COMPLETED:
        this.barState = PlayerBarState.PAUSED
        break
      case AudioState.ERROR:
        this.barState = PlayerBarState.EMPTY
        break
    }

    const song = AudioService.getCurrentSong()
    if (song !== null) {
      this.songName = song.title
      this.artistName = song.artist
    }
  }

  async checkLastPlayHistory(): Promise<void> {
    try {
      const userData = await AuthService.restoreLogin()
      if (userData === null) {
        this.barState = PlayerBarState.EMPTY
        return
      }

      const last = await DatabaseService.getLastPlayHistory(userData.userId)
      if (last !== null) {
        const song = await DatabaseService.getSongById(last.songId)
        if (song !== null) {
          this.songName = song.title
          this.artistName = song.artist
          this.barState = PlayerBarState.PAUSED
          hilog.info(DOMAIN, TAG, 'Restored last play: %{public}s', song.title)
          return
        }
      }
      this.barState = PlayerBarState.EMPTY
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'Check history failed: %{public}s', (err as Error).message)
      this.barState = PlayerBarState.EMPTY
    }
  }

  togglePlay(): void {
    const state = AudioService.getState()
    if (state === AudioState.LOADING) return
    if (state === AudioState.PLAYING) {
      AudioService.pause()
    } else if (state === AudioState.PAUSED || state === AudioState.READY) {
      AudioService.play()
    }
  }

  async playSong(song: Song): Promise<void> {
    await AudioService.playSong(song)
    this.recordHistory(song)
  }

  async playPlaylist(songs: Song[], startIndex: number): Promise<void> {
    await AudioService.setPlaylist(songs, startIndex)
  }

  async playNext(): Promise<void> {
    await AudioService.playNext()
  }

  async playPrevious(): Promise<void> {
    await AudioService.playPrevious()
  }

  async seekTo(ms: number): Promise<void> {
    await AudioService.seekTo(ms)
  }

  openPlaylist(): void {
    hilog.info(DOMAIN, TAG, 'Open playlist — TODO')
  }

  private async recordHistory(song: Song): Promise<void> {
    try {
      const userData = await AuthService.restoreLogin()
      if (userData === null) {
        return
      }
      const history = PlayHistory.create({
        userId: userData.userId,
        songId: song.id,
        playTime: Date.now(),
        progress: 0
      })
      await DatabaseService.insertPlayHistory(history)
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'Record history failed: %{public}s', (err as Error).message)
    }
  }
}

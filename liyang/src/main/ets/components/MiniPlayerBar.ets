/**
 * MiniPlayerBar — 底部悬浮播放控制栏
 *
 * 深灰半透明毛玻璃背景 + 顶部进度条 + 圆形封面 + 单行歌名-歌手 + 播放键 + 列表键
 */
import { AudioService, AudioState } from '../service/AudioService'
import { AuthService } from '../service/AuthService'
import { DatabaseService } from '../service/DatabaseService'
import { PlaybackStateService } from '../service/PlaybackStateService'
import { PlaybackSession } from '../model/PlaybackSession'
import { CachedImage } from './CachedImage'
import { hilog } from '@kit.PerformanceAnalysisKit'
import { promptAction } from '@kit.ArkUI'

const DOMAIN = 0x0006
const TAG = 'MiniPlayerBar'

export enum PlayerBarState {
  EMPTY = 0,
  PAUSED = 1,
  PLAYING = 2,
  LOADING = 3
}

@Component
export struct MiniPlayerBar {
  @State barState: PlayerBarState = PlayerBarState.EMPTY
  @State songName: string = ''
  @State artistName: string = ''
  @State coverUrl: string = ''
  @State currentTime: number = 0
  @State duration: number = 0
  @State discRotation: number = 0
  /** 远端设备播放会话 */
  @State remoteSession: PlaybackSession | null = null
  @State remoteLoading: boolean = false
  @StorageLink('remoteSessionTrigger') @Watch('onRemoteSessionTrigger') remoteSessionTrigger: number = 0
  onBarClick: () => void = () => {}
  onOpenPlaylist: () => void = () => {}

  private stateHandler: ((state: AudioState) => void) | null = null
  private progressHandler: ((currentTime: number, duration: number) => void) | null = null
  private rotationTimer: number = -1

  aboutToAppear(): void {
    AppStorage.setOrCreate('remoteSessionTrigger', 0)
    this.stateHandler = (state: AudioState) => {
      this.onAudioStateChange(state)
    }
    this.progressHandler = (currentTime: number, duration: number) => {
      this.currentTime = currentTime
      this.duration = duration
    }
    AudioService.addStateListener(this.stateHandler)
    AudioService.addProgressListener(this.progressHandler)
    this.loadLastPlayHistory()
    this.checkRemoteSession()

    const currentState = AudioService.getState()
    if (currentState !== AudioState.IDLE) {
      this.syncFromAudioState(currentState)
    }
  }

  aboutToDisappear(): void {
    this.stopDiscRotation()
    if (this.stateHandler !== null) {
      AudioService.removeStateListener(this.stateHandler)
      this.stateHandler = null
    }
    if (this.progressHandler !== null) {
      AudioService.removeProgressListener(this.progressHandler)
      this.progressHandler = null
    }
  }

  private onAudioStateChange(state: AudioState): void {
    this.syncFromAudioState(state)
  }

  private syncFromAudioState(state: AudioState): void {
    switch (state) {
      case AudioState.IDLE:
      case AudioState.STOPPED:
        this.barState = PlayerBarState.EMPTY
        this.stopDiscRotation()
        break
      case AudioState.LOADING:
        this.barState = PlayerBarState.LOADING
        this.stopDiscRotation()
        break
      case AudioState.READY:
      case AudioState.PAUSED:
        this.barState = PlayerBarState.PAUSED
        this.stopDiscRotation()
        break
      case AudioState.PLAYING:
        this.barState = PlayerBarState.PLAYING
        this.startDiscRotation()
        break
      case AudioState.COMPLETED:
        this.barState = PlayerBarState.PAUSED
        this.stopDiscRotation()
        break
      case AudioState.ERROR:
        this.barState = PlayerBarState.EMPTY
        this.stopDiscRotation()
        break
    }

    const song = AudioService.getCurrentSong()
    if (song !== null) {
      this.songName = song.title
      this.artistName = song.artist
      if (song.coverUrl.length > 0 && song.coverUrl !== this.coverUrl) {
        this.coverUrl = song.coverUrl
      }
    }
  }

  private startDiscRotation(): void {
    if (this.rotationTimer !== -1) return
    this.rotationTimer = setInterval(() => {
      this.discRotation = (this.discRotation + 0.6) % 360
    }, 16)
  }

  private stopDiscRotation(): void {
    if (this.rotationTimer !== -1) {
      clearInterval(this.rotationTimer)
      this.rotationTimer = -1
    }
  }

  private async loadLastPlayHistory(): Promise<void> {
    try {
      const userData = await AuthService.restoreLogin()
      if (userData === null) {
        return
      }
      const last = await DatabaseService.getLastPlayHistory(userData.userId)
      if (last !== null) {
        const song = await DatabaseService.getSongById(last.songId)
        if (song !== null && this.barState === PlayerBarState.EMPTY) {
          this.songName = song.title
          this.artistName = song.artist
          this.barState = PlayerBarState.PAUSED
          if (song.coverUrl.length > 0) {
            this.coverUrl = song.coverUrl
          }
        }
      }
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'Check history failed: %{public}s', (err as Error).message)
    }
  }

  private async checkRemoteSession(): Promise<void> {
    try {
      const session = await PlaybackStateService.fetchRemoteState()
      this.remoteSession = session
    } catch (_) {
      this.remoteSession = null
    }
  }

  onRemoteSessionTrigger(): void {
    this.checkRemoteSession()
  }

  private async onSyncRemotePlayback(): Promise<void> {
    if (this.remoteSession === null || this.remoteLoading) return
    this.remoteLoading = true
    try {
      const result = await PlaybackStateService.applyRemoteState(this.remoteSession)
      if (result === 'ok') {
        promptAction.showToast({ message: '已接续播放', duration: 2000 })
        this.remoteSession = null
      } else {
        promptAction.showToast({ message: result, duration: 2000 })
      }
    } catch (_) {
      promptAction.showToast({ message: '接续失败', duration: 2000 })
    } finally {
      this.remoteLoading = false
    }
  }

  private togglePlay(): void {
    const state = AudioService.getState()
    if (state === AudioState.LOADING) return
    if (state === AudioState.PLAYING) {
      AudioService.pause()
    } else if (state === AudioState.PAUSED || state === AudioState.READY) {
      AudioService.play()
    }
  }

  private getProgressPercent(): number {
    if (this.duration <= 0) {
      return 0
    }
    return Math.min(100, (this.currentTime / this.duration) * 100)
  }

  build() {
    Stack({ alignContent: Alignment.Top }) {
      Column() {
        Row() {
          Column() {
            CachedImage({
              url: this.coverUrl,
              imgWidth: 36,
              imgHeight: 36,
              imgRadius: 18,
              fallbackColor: '#2A2A2A'
            })
          }
          .width(40)
          .height(40)
          .borderRadius(20)
          .border({ width: 1, color: '#555555' })
          .backgroundColor('#2A2A2A')
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
          .clip(true)
          .rotate({ angle: this.barState === PlayerBarState.PLAYING ? this.discRotation : 0 })

          Text(this.barState === PlayerBarState.EMPTY
            ? (this.remoteSession !== null
              ? `从 ${this.remoteSession.deviceName || '其它设备'} 接续播放`
              : '暂无歌曲')
            : this.songName + (this.artistName.length > 0 ? ' - ' + this.artistName : ''))
            .fontSize(14)
            .fontColor(this.barState === PlayerBarState.EMPTY
              ? (this.remoteSession !== null ? '#C0A87C' : '#999999')
              : '#FFFFFF')
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .layoutWeight(1)
            .margin({ left: 10 })
            .onClick(() => {
              if (this.barState === PlayerBarState.EMPTY && this.remoteSession !== null) {
                this.onSyncRemotePlayback()
              } else if (this.barState !== PlayerBarState.EMPTY) {
                this.onBarClick()
              }
            })

          Row() {
            Button() {
              if (this.barState === PlayerBarState.LOADING) {
                LoadingProgress()
                  .width(14)
                  .height(14)
                  .color('#FFFFFF')
              } else if (this.barState === PlayerBarState.PLAYING) {
                Image($rawfile('icon_pause.svg'))
                  .width(14)
                  .height(14)
                  .fillColor('#FFFFFF')
              } else {
                Image($rawfile('icon_play.svg'))
                  .width(14)
                  .height(14)
                  .fillColor(this.barState === PlayerBarState.EMPTY ? '#666666' : '#FFFFFF')
              }
            }
            .width(28)
            .height(28)
            .borderRadius(14)
            .border({ width: 1.5, color: this.barState === PlayerBarState.EMPTY ? '#444444' : this.barState === PlayerBarState.LOADING ? '#555555' : '#FFFFFF' })
            .backgroundColor(Color.Transparent)
            .enabled(this.barState === PlayerBarState.PLAYING || this.barState === PlayerBarState.PAUSED)
            .onClick(() => {
              this.togglePlay()
            })
            .margin({ right: 16 })

            Image($rawfile('icon_playlist.svg'))
              .width(22)
              .height(22)
              .fillColor('#FFFFFF')
              .onClick(() => { this.onOpenPlaylist() })
          }
          .alignItems(VerticalAlign.Center)
        }
        .width('100%')
        .height(56)
        .padding({ left: 12, right: 16 })
        .alignItems(VerticalAlign.Center)
      }
      .width('100%')
      .height('100%')

      Row() {
        Column()
          .width(`${this.getProgressPercent()}%`)
          .height(1.5)
          .backgroundColor('#EC4141')

        Column()
          .layoutWeight(1)
          .height(1.5)
          .backgroundColor('#2A2A2A')
      }
      .width('100%')
      .height(1.5)
    }
    .width('100%')
    .height(56)
    .backgroundColor('#121212')
    .opacity(0.92)
    .border({ width: { top: 0.5 }, color: '#2A2A2A' })
  }
}

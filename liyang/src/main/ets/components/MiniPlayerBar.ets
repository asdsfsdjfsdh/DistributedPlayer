/**
 * MiniPlayerBar — 底部悬浮播放控制栏
 *
 * 深灰半透明毛玻璃背景 + 顶部进度条 + 圆形封面 + 单行歌名-歌手 + 播放键 + 列表键
 */
import { AudioService, AudioState } from '../service/AudioService'
import { AuthService } from '../service/AuthService'
import { DatabaseService } from '../service/DatabaseService'
import { hilog } from '@kit.PerformanceAnalysisKit'

const DOMAIN = 0x0006
const TAG = 'MiniPlayerBar'

export enum PlayerBarState {
  EMPTY = 0,
  PAUSED = 1,
  PLAYING = 2
}

@Component
export struct MiniPlayerBar {
  @State barState: PlayerBarState = PlayerBarState.EMPTY
  @State songName: string = ''
  @State artistName: string = ''
  @State currentTime: number = 0
  @State duration: number = 0
  onBarClick: () => void = () => {}

  private stateHandler: ((state: AudioState) => void) | null = null
  private progressHandler: ((currentTime: number, duration: number) => void) | null = null

  aboutToAppear(): void {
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

    const currentState = AudioService.getState()
    if (currentState !== AudioState.IDLE) {
      this.syncFromAudioState(currentState)
    }
  }

  aboutToDisappear(): void {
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
        break
      case AudioState.LOADING:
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
        }
      }
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'Check history failed: %{public}s', (err as Error).message)
    }
  }

  private togglePlay(): void {
    const state = AudioService.getState()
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
        // 主体内容
        Row() {
          // 左侧：圆形封面
          Column() {
            Column()
              .width(16)
              .height(16)
              .borderRadius(8)
              .backgroundColor(
                this.barState === PlayerBarState.EMPTY ? '#444444' :
                this.barState === PlayerBarState.PLAYING ? '#EC4141' : '#666666'
              )
          }
          .width(40)
          .height(40)
          .borderRadius(20)
          .border({ width: 1, color: '#555555' })
          .backgroundColor('#2A2A2A')
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
          .clip(true)

          // 中间：单行 歌名 - 歌手
          Text(this.barState === PlayerBarState.EMPTY
            ? '暂无歌曲'
            : this.songName + (this.artistName.length > 0 ? ' - ' + this.artistName : ''))
            .fontSize(14)
            .fontColor(this.barState === PlayerBarState.EMPTY ? '#999999' : '#FFFFFF')
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .layoutWeight(1)
            .margin({ left: 10 })
            .onClick(() => {
              if (this.barState !== PlayerBarState.EMPTY) {
                this.onBarClick()
              }
            })

          // 右侧：描边播放键 + 列表图标
          Row() {
            // 播放/暂停键 — 白色描边圆
            Button() {
              if (this.barState === PlayerBarState.PLAYING) {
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
            .border({ width: 1.5, color: this.barState === PlayerBarState.EMPTY ? '#444444' : '#FFFFFF' })
            .backgroundColor(Color.Transparent)
            .enabled(this.barState !== PlayerBarState.EMPTY)
            .onClick(() => {
              this.togglePlay()
            })
            .margin({ right: 16 })

            // 播放列表图标 — 线性无背景
            Image($rawfile('icon_playlist.svg'))
              .width(22)
              .height(22)
              .fillColor('#FFFFFF')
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

      // 顶部进度条 — 1.5vp 极细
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

/**
 * MiniPlayerBar — 底部音乐控制条
 *
 * 状态机驱动：
 *   EMPTY   — 暂无歌曲（无历史记录），显示占位
 *   PAUSED  — 暂停中（有历史记录，显示上次歌曲），显示播放图标
 *   PLAYING — 播放中，显示暂停图标
 *
 * 通过直接监听 AudioService 回调更新 @State，不依赖 @Observed / @ObjectLink。
 * 水平布局：圆形唱片占位 + 歌名(加粗) + 歌手(小字) + 播放键 + 歌单键
 * 所有图标使用 SVG 资源，通过 fillColor 动态着色
 */
import { AudioService, AudioState } from '../service/AudioService'
import { AuthService } from '../service/AuthService'
import { DatabaseService } from '../service/DatabaseService'
import { hilog } from '@kit.PerformanceAnalysisKit'

const DOMAIN = 0x0006
const TAG = 'MiniPlayerBar'

/**
 * 播放栏状态枚举
 */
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
  /** 点击歌曲信息区域（非按钮）跳转播放页 */
  onBarClick: () => void = () => {}

  private stateHandler: ((state: AudioState) => void) | null = null

  aboutToAppear(): void {
    this.stateHandler = (state: AudioState) => {
      this.onAudioStateChange(state)
    }
    AudioService.addStateListener(this.stateHandler)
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
          hilog.info(DOMAIN, TAG, 'Restored last play: %{public}s', song.title)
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

  build() {
    Row() {
      // 左侧：圆形唱片占位 + 歌名歌手（整体可点击进入播放页）
      Row() {
        // 圆形唱片占位
        Column() {
          Column()
            .width(20)
            .height(20)
            .borderRadius(10)
            .backgroundColor(
              this.barState === PlayerBarState.EMPTY ? '#444444' :
              this.barState === PlayerBarState.PLAYING ? '#EC4141' : '#666666'
            )
        }
        .width(36)
        .height(36)
        .borderRadius(18)
        .border({ width: 1.5, color: '#555555' })
        .backgroundColor('#2A2A2A')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .clip(true)

        // 歌名 + 歌手（垂直排列）
        Column() {
          Text(this.barState === PlayerBarState.EMPTY ? '暂无歌曲' : this.songName)
            .fontSize(14)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.barState === PlayerBarState.EMPTY ? '#999999' : '#FFFFFF')
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .width('100%')

          if (this.barState !== PlayerBarState.EMPTY) {
            Text(this.artistName)
              .fontSize(12)
              .fontColor('#B3B3B3')
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .width('100%')
              .margin({ top: 2 })
          }
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        .margin({ left: 12 })
      }
      .layoutWeight(1)
      .height('100%')
      .alignItems(VerticalAlign.Center)
      .onClick(() => {
        if (this.barState !== PlayerBarState.EMPTY) {
          this.onBarClick()
        }
      })

      // 右侧按钮区
      Row() {
        // 播放/暂停键
        Button() {
          if (this.barState === PlayerBarState.PLAYING) {
            Image($rawfile('icon_pause.svg'))
              .width(20)
              .height(20)
              .fillColor('#FFFFFF')
          } else {
            Image($rawfile('icon_play.svg'))
              .width(22)
              .height(22)
              .fillColor(this.barState === PlayerBarState.EMPTY ? '#666666' : '#FFFFFF')
          }
        }
        .width(36)
        .height(36)
        .borderRadius(18)
        .backgroundColor(this.barState === PlayerBarState.EMPTY ? '#333333' : '#EC4141')
        .enabled(this.barState !== PlayerBarState.EMPTY)
        .onClick(() => {
          this.togglePlay()
        })

        // 歌单键
        Button() {
          Image($rawfile('icon_playlist.svg'))
            .width(20)
            .height(20)
            .fillColor('#999999')
        }
        .width(36)
        .height(36)
        .borderRadius(18)
        .backgroundColor('#2A2A2A')
        .border({ width: 1, color: '#555555' })
      }
      .margin({ right: 12 })
    }
    .width('100%')
    .height(56)
    .backgroundColor('#252525')
  }
}

/**
 * MiniPlayerBar — 底部音乐控制条（单例组件）
 *
 * 状态机驱动：
 *   EMPTY   — 暂无歌曲（无历史记录），显示占位
 *   PAUSED  — 暂停中（有历史记录，显示上次歌曲），播放键显示 ▸
 *   PLAYING — 播放中，播放键显示 ‖
 *
 * 水平布局：圆形唱片占位 + 歌名(加粗) + 歌手(小字) + ▸播放键 + ≡歌单键
 */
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
  @Prop state: PlayerBarState = PlayerBarState.EMPTY
  @Prop songName: string = ''
  @Prop artistName: string = ''
  onPlayClick: () => void = () => {}
  onPlaylistClick: () => void = () => {}

  build() {
    Row() {
      // 左侧：圆形唱片占位
      Column() {
        Column()
          .width(20)
          .height(20)
          .borderRadius(10)
          .backgroundColor(
            this.state === PlayerBarState.EMPTY ? '#444444' :
            this.state === PlayerBarState.PLAYING ? '#EC4141' : '#666666'
          )
      }
      .width(36)
      .height(36)
      .borderRadius(18)
      .border({ width: 1.5, color: '#555555' })
      .backgroundColor('#2A2A2A')
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
      .margin({ left: 12 })
      .clip(true)

      // 歌名 + 歌手（垂直排列）
      Column() {
        // 歌名行：无歌曲时显示"暂无歌曲"
        Text(this.state === PlayerBarState.EMPTY ? '暂无歌曲' : this.songName)
          .fontSize(14)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.state === PlayerBarState.EMPTY ? '#999999' : '#FFFFFF')
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')

        // 歌手行：仅在有歌曲时显示
        if (this.state !== PlayerBarState.EMPTY) {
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

      // 右侧按钮区
      Row() {
        // 播放/暂停键
        Button() {
          if (this.state === PlayerBarState.PLAYING) {
            Text('‖')
              .fontSize(16)
              .fontColor('#FFFFFF')
          } else {
            Text('▸')
              .fontSize(14)
              .fontColor(this.state === PlayerBarState.EMPTY ? '#666666' : '#FFFFFF')
          }
        }
        .width(36)
        .height(36)
        .borderRadius(18)
        .backgroundColor(this.state === PlayerBarState.EMPTY ? '#333333' : '#EC4141')
        .enabled(this.state !== PlayerBarState.EMPTY)
        .onClick(() => {
          this.onPlayClick()
        })

        // 歌单键
        Button() {
          Text('≡')
            .fontSize(18)
            .fontColor('#999999')
        }
        .width(36)
        .height(36)
        .borderRadius(18)
        .backgroundColor('#2A2A2A')
        .border({ width: 1, color: '#555555' })
        .onClick(() => {
          this.onPlaylistClick()
        })
      }
      .margin({ right: 12 })
    }
    .width('100%')
    .height(56)
    .backgroundColor('#252525')
  }
}

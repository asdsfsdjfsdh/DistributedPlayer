/**
 * MiniPlayerBar — 底部音乐控制条
 *
 * 状态机驱动：
 *   EMPTY   — 暂无歌曲（无历史记录），显示占位
 *   PAUSED  — 暂停中（有历史记录，显示上次歌曲），显示播放图标
 *   PLAYING — 播放中，显示暂停图标
 *
 * 通过 @ObjectLink 从父级 PlayerViewModel 获取状态，不自行管理业务逻辑。
 * 水平布局：圆形唱片占位 + 歌名(加粗) + 歌手(小字) + 播放键 + 歌单键
 * 所有图标使用 SVG 资源，通过 fillColor 动态着色
 */
import { PlayerViewModel } from '../viewmodel/PlayerViewModel'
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
  @ObjectLink viewModel: PlayerViewModel

  build() {
    Row() {
      // 左侧：圆形唱片占位
      Column() {
        Column()
          .width(20)
          .height(20)
          .borderRadius(10)
          .backgroundColor(
            this.viewModel.barState === PlayerBarState.EMPTY ? '#444444' :
            this.viewModel.barState === PlayerBarState.PLAYING ? '#EC4141' : '#666666'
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
        Text(this.viewModel.barState === PlayerBarState.EMPTY ? '暂无歌曲' : this.viewModel.songName)
          .fontSize(14)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.viewModel.barState === PlayerBarState.EMPTY ? '#999999' : '#FFFFFF')
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')

        if (this.viewModel.barState !== PlayerBarState.EMPTY) {
          Text(this.viewModel.artistName)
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
          if (this.viewModel.barState === PlayerBarState.PLAYING) {
            Image($rawfile('icon_pause.svg'))
              .width(20)
              .height(20)
              .fillColor('#FFFFFF')
          } else {
            Image($rawfile('icon_play.svg'))
              .width(22)
              .height(22)
              .fillColor(this.viewModel.barState === PlayerBarState.EMPTY ? '#666666' : '#FFFFFF')
          }
        }
        .width(36)
        .height(36)
        .borderRadius(18)
        .backgroundColor(this.viewModel.barState === PlayerBarState.EMPTY ? '#333333' : '#EC4141')
        .enabled(this.viewModel.barState !== PlayerBarState.EMPTY)
        .onClick(() => {
          this.viewModel.togglePlay()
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
        .onClick(() => {
          this.viewModel.openPlaylist()
        })
      }
      .margin({ right: 12 })
    }
    .width('100%')
    .height(56)
    .backgroundColor('#252525')
  }
}

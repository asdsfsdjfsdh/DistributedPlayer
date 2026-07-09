/**
 * PlaylistDrawer — 播放队列底部抽屉
 *
 * MiniPlayerBar 列表图标 → 从底部滑入 → 显示当前队列
 * 点击歌曲切歌, 点击 X 移除, 点击遮罩/关闭收起
 */
import { AudioService } from '../service/AudioService'
import { Song } from '../model/Song'
import { hilog } from '@kit.PerformanceAnalysisKit'

const DOMAIN = 0x000F
const TAG = 'PlaylistDrawer'

@Component
export struct PlaylistDrawer {
  @Prop visible: boolean = false
  @State playlist: Song[] = []
  @State currentIndex: number = -1
  onClose: () => void = () => {}

  private refreshTimer: number = -1

  aboutToAppear(): void {
    this.refresh()
    this.refreshTimer = setInterval(() => { this.refresh() }, 500)
  }

  aboutToDisappear(): void {
    if (this.refreshTimer >= 0) {
      clearInterval(this.refreshTimer)
      this.refreshTimer = -1
    }
  }

  private refresh(): void {
    const list = AudioService.getPlaylist()
    const idx = AudioService.getCurrentIndex()
    if (this.playlist.length !== list.length || this.currentIndex !== idx) {
      this.playlist = [...list]
      this.currentIndex = idx
    }
  }

  private onTapSong(index: number): void {
    AudioService.skipTo(index)
    this.onClose()
  }

  private onRemoveSong(index: number): void {
    AudioService.removeAtIndex(index)
    this.refresh()
    if (this.playlist.length === 0) {
      this.onClose()
    }
  }

  private getSongCount(): string {
    return this.playlist.length > 0 ? `${this.playlist.length}首` : '播放队列'
  }

  build() {
    if (!this.visible) {
      // 保持组件挂载以维持定时器, 但渲染空节点
      Column().width(0).height(0)
    } else {
      Stack() {
        // 半透明遮罩
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor('rgba(0,0,0,0.5)')
          .onClick(() => { this.onClose() })

        // 抽屉面板
        Column() {
          // 拖动把手
          Row() {
            Column()
              .width(28).height(4)
              .borderRadius(2)
              .backgroundColor('#555555')
          }
          .width('100%').height(28)
          .justifyContent(FlexAlign.Center)

          // Header
          Row() {
            Text(this.getSongCount())
              .fontSize(16).fontWeight(FontWeight.Medium).fontColor('#FFFFFF')

            Blank()

            Text('关闭')
              .fontSize(14).fontColor('#888888')
              .onClick(() => { this.onClose() })
          }
          .width('100%')
          .height(44)
          .padding({ left: 16, right: 16 })
          .alignItems(VerticalAlign.Center)

          Divider().color('#2A2A2A').strokeWidth(0.5).margin({ left: 16, right: 16 })

          // 歌曲列表
          if (this.playlist.length === 0) {
            Column() {
              Blank(40)
              Image($rawfile('icon_playlist.svg'))
                .width(36).height(36).fillColor('#555555').margin({ bottom: 12 })
              Text('播放队列为空')
                .fontSize(14).fontColor('#666666')
              Blank(40)
            }
            .width('100%').layoutWeight(1)
            .justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
          } else {
            Scroll() {
              Column() {
                ForEach(this.playlist, (song: Song, index: number) => {
                  Row() {
                    // 序号
                    Text(`${index + 1}`)
                      .fontSize(14)
                      .fontColor(index === this.currentIndex ? '#EC4141' : '#666666')
                      .fontWeight(index === this.currentIndex ? FontWeight.Medium : FontWeight.Normal)
                      .width(30)
                      .textAlign(TextAlign.Center)
                      .margin({ right: 12 })

                    // 歌名 + 歌手
                    Column() {
                      Text(song.title)
                        .fontSize(15)
                        .fontColor(index === this.currentIndex ? '#FFFFFF' : '#CCCCCC')
                        .maxLines(1)
                        .textOverflow({ overflow: TextOverflow.Ellipsis })

                      Text(song.artist || '未知')
                        .fontSize(12)
                        .fontColor('#888888')
                        .maxLines(1)
                        .textOverflow({ overflow: TextOverflow.Ellipsis })
                        .margin({ top: 2 })
                    }
                    .layoutWeight(1)
                    .alignItems(HorizontalAlign.Start)

                    // 删除按钮
                    Image($rawfile('icon_trash.svg'))
                      .width(18).height(18)
                      .fillColor('#666666')
                      .margin({ left: 8, right: 4 })
                      .onClick(() => { this.onRemoveSong(index) })
                  }
                  .width('100%')
                  .height(56)
                  .padding({ left: 16, right: 16 })
                  .alignItems(VerticalAlign.Center)
                  .backgroundColor(index === this.currentIndex ? '#1A1A1A' : Color.Transparent)
                  .onClick(() => { this.onTapSong(index) })
                })
              }
            }
            .scrollable(ScrollDirection.Vertical)
            .scrollBar(BarState.Off)
            .layoutWeight(1)
            .width('100%')
          }

          // 安全区占位
          Blank(20)
        }
        .width('100%')
        .height('58%')
        .backgroundColor('#1E1E1E')
        .borderRadius({ topLeft: 16, topRight: 16 })
      }
      .width('100%')
      .height('100%')
      .transition(TransitionEffect.OPACITY.animation({ duration: 280, curve: Curve.EaseOut }))
    }
  }
}

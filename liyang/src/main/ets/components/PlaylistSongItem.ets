/**
 * PlaylistSongItem — 歌单内歌曲行
 *
 * 48vp 方形封面(网络封面优先, 无则微渐变占位) + 歌名(含可选标签) + 歌手-专辑 + 三点更多
 * 行高 60vp，无边框线，紧凑精致
 * 三点按钮可点击，触发 onMoreClick 回调（打开 SongActionSheet）
 */
import { CachedImage } from './CachedImage'

@Component
export struct PlaylistSongItem {
  @Prop index: number = 0
  @Prop title: string = ''
  @Prop artist: string = ''
  @Prop album: string = ''
  @Prop coverColor: string = '#333333'
  @Prop coverUrl: string = ''
  @Prop tag: string = ''
  onPlay: () => void = () => {}
  onMoreClick: () => void = () => {}

  build() {
    Row() {
      // 方形封面 — 优先网络缓存, 否则微渐变占位
      if (this.coverUrl.length > 0) {
        CachedImage({
          url: this.coverUrl,
          imgWidth: 48,
          imgHeight: 48,
          imgRadius: 8,
          fallbackColor: this.coverColor
        })
      } else {
        Column() {
          Image($rawfile('icon_music.svg'))
            .width(18)
            .height(18)
            .fillColor('#FFFFFF')
        }
        .width(48)
        .height(48)
        .borderRadius(8)
        .linearGradient({
          angle: 135,
          colors: [[this.coverColor, 0.0], [this.coverColor + 'CC', 1.0]]
        })
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      }

      // 歌曲信息
      Column() {
        Row() {
          if (this.tag.length > 0) {
            Text(this.tag)
              .fontSize(9)
              .fontColor('#FFFFFF')
              .padding({ left: 4, right: 4, top: 1, bottom: 1 })
              .borderRadius(4)
              .backgroundColor('#EC4141')
              .margin({ right: 6 })
          }

          Text(this.title)
            .fontSize(15)
            .fontColor('#FFFFFF')
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .layoutWeight(1)
        }
        .margin({ bottom: 4 })

        Text(this.artist + (this.album.length > 0 ? ' - ' + this.album : ''))
          .fontSize(12)
          .fontColor('#666666')
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      .margin({ left: 12 })

      // 三点更多 — 可点击
      Row() {
        Column().width(2.5).height(2.5).borderRadius(1.25).backgroundColor('#888888')
        Column().width(2.5).height(2.5).borderRadius(1.25).backgroundColor('#888888').margin({ left: 4 })
        Column().width(2.5).height(2.5).borderRadius(1.25).backgroundColor('#888888').margin({ left: 4 })
      }
      .width(24)
      .height(24)
      .justifyContent(FlexAlign.Center)
      .alignItems(VerticalAlign.Center)
      .onClick(() => {
        this.onMoreClick()
      })
    }
    .width('100%')
    .height(60)
    .padding({ left: 16, right: 16 })
    .alignItems(VerticalAlign.Center)
    .onClick(() => {
      this.onPlay()
    })
  }
}

/**
 * RecommendSongItem — 推荐歌曲列表行组件
 *
 * 布局：[48x48封面] [歌名+歌手] [关注] [播放]，高 66vp。
 */
import { CachedImage } from './CachedImage'

@Component
export struct RecommendSongItem {
  @Prop title: string = ''
  @Prop artist: string = ''
  @Prop coverColor: string = '#333333'
  @Prop coverUrl: string = ''
  @Prop isFollowed: boolean = false
  onItemClick: () => void = () => {}
  onFollowClick: () => void = () => {}

  build() {
    Row() {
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
            .width(22)
            .height(22)
            .fillColor('#B3B3B3')
        }
        .width(48)
        .height(48)
        .borderRadius(8)
        .backgroundColor(this.coverColor)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      }

      Column() {
        Text(this.title)
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor('#FFFFFF')
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .margin({ bottom: 3 })

        Text(this.artist)
          .fontSize(12)
          .fontColor('#999999')
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      .margin({ left: 12, right: 8 })

      Button() {
        Image($rawfile(this.isFollowed ? 'icon_heart_filled.svg' : 'icon_heart_outline.svg'))
          .width(16)
          .height(16)
          .fillColor(this.isFollowed ? '#EC4141' : '#999999')
      }
      .width(32)
      .height(32)
      .borderRadius(16)
      .backgroundColor(Color.Transparent)
      .onClick(() => {
        this.onFollowClick()
      })

      Button() {
        Image($rawfile('icon_play.svg'))
          .width(14)
          .height(14)
          .fillColor('#EC4141')
      }
      .width(28)
      .height(28)
      .borderRadius(14)
      .backgroundColor(Color.Transparent)
      .border({ width: 1, color: '#EC4141' })
      .margin({ left: 4 })
    }
    .width('100%')
    .height(66)
    .padding({ left: 16, right: 16 })
    .alignItems(VerticalAlign.Center)
    .onClick(() => {
      this.onItemClick()
    })
  }
}

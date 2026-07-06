/**
 * RecommendSongItem — 推荐歌曲列表行组件
 *
 * 用于首页推荐区 Swiper 页面内，每行展示一首推荐歌曲。
 * 布局：彩色封面占位 + 歌名歌手 + 播放按钮，高 66vp。
 */
@Component
export struct RecommendSongItem {
  @Prop title: string = ''
  @Prop artist: string = ''
  @Prop coverColor: string = '#333333'
  onItemClick: () => void = () => {}

  build() {
    Row() {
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
      .margin({ left: 12, right: 12 })

      Button() {
        Image($rawfile('icon_play.svg'))
          .width(16)
          .height(16)
          .fillColor('#EC4141')
      }
      .width(32)
      .height(32)
      .borderRadius(16)
      .backgroundColor(Color.Transparent)
      .border({ width: 1, color: '#EC4141' })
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

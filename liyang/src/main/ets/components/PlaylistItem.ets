/**
 * PlaylistItem — 歌单条目行组件
 *
 * 用于「我的」页面歌单列表，含封面 + 歌单名/歌曲数·播放量 + 右侧按钮。
 * isFavorite 时显示黑色实心「心动模式」按钮，否则显示 ··· 按钮。
 */
import { CachedImage } from './CachedImage'

@Component
export struct PlaylistItem {
  @Prop name: string = ''
  @Prop songCount: number = 0
  @Prop playCount: string = ''
  @Prop creatorName: string = ''
  @Prop coverColor: string = '#333333'
  @Prop coverUrl: string = ''
  @Prop isFavorite: boolean = false
  onItemClick: () => void = () => {}
  onMoreClick: () => void = () => {}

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
            .fillColor('#FFFFFF')
        }
        .width(48)
        .height(48)
        .borderRadius(8)
        .backgroundColor(this.coverColor)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      }

      Column() {
        Text(this.name)
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor('#FFFFFF')
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .margin({ bottom: 3 })

        Text(this.songCount.toString() + '首 · 播放 ' + this.playCount + '次')
          .fontSize(11)
          .fontColor('#999999')
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      .margin({ left: 12 })

      if (this.isFavorite) {
        Row() {
          Image($rawfile('icon_music.svg'))
            .width(12)
            .height(12)
            .fillColor('#FFFFFF')
            .margin({ right: 4 })

          Text('心动模式')
            .fontSize(11)
            .fontColor('#FFFFFF')
        }
        .height(28)
        .padding({ left: 8, right: 10 })
        .borderRadius(14)
        .backgroundColor('#2E2E2E')
        .onClick(() => {
          this.onMoreClick()
        })
      } else {
        Button() {
          Text('···')
            .fontSize(14)
            .fontColor('#999999')
        }
        .width(32)
        .height(32)
        .backgroundColor(Color.Transparent)
        .onClick(() => {
          this.onMoreClick()
        })
      }
    }
    .width('100%')
    .height(60)
    .padding({ left: 20, right: 12 })
    .alignItems(VerticalAlign.Center)
    .onClick(() => {
      this.onItemClick()
    })
  }
}

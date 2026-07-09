/**
 * SongCollectionHeader — 歌单/收藏/搜索结果 通用头部模板
 *
 * 包含: 模糊封面背景 + 封面大图 + 标题/副标题/描述 + 胶囊按钮 + 播放全部栏
 */
import { CachedImage } from './CachedImage'

@Component
export struct SongCollectionHeader {
  @Prop coverUrl: string = ''
  @Prop title: string = ''
  @Prop subtitle: string = ''
  @Prop description: string = ''
  @Prop coverFallbackIcon: Resource = $rawfile('icon_cover_placeholder.svg')
  @Prop coverFallbackBg: ResourceColor = '#2A2A2A'
  @Prop pill1Icon: Resource = $rawfile('icon_share.svg')
  @Prop pill1Text: string = ''
  @Prop pill2Icon: Resource = $rawfile('icon_comment.svg')
  @Prop pill2Text: string = ''
  @Prop pill3Icon: Resource = $rawfile('icon_heart.svg')
  @Prop pill3Text: string = ''
  @Prop isPill3Active: boolean = false
  @Prop playBarSubtitle: string = ''
  onPlayAll: () => void = () => {}
  onPill3Click: () => void = () => {}
  onPill2Click: () => void = () => {}

  build() {
    Column() {
      // ===== 封面虚化背景 + 头部信息 =====
      Stack({ alignContent: Alignment.Top }) {
        if (this.coverUrl.length > 0) {
          CachedImage({
            url: this.coverUrl,
            imgWidth: '100%',
            imgHeight: 380,
            imgRadius: 0,
            fallbackColor: '#1A1A1A'
          })
            .width('100%')
            .height(380)
            .blur(50)
            .brightness(0.3)
        } else {
          Column()
            .width('100%')
            .height(380)
            .linearGradient({ angle: 180, colors: [['#2A2A2A', 0.0], ['#1A1A1A', 1.0]] })
        }

        Column() {
          if (this.coverUrl.length > 0) {
            CachedImage({
              url: this.coverUrl,
              imgWidth: '55%',
              imgHeight: '55%',
              imgRadius: 12,
              fallbackColor: '#2A2A2A'
            })
              .aspectRatio(1)
              .margin({ bottom: 12 })
          } else {
            Column() {
              Image(this.coverFallbackIcon)
                .width(36)
                .height(36)
                .fillColor('#888888')
            }
            .width('55%')
            .aspectRatio(1)
            .borderRadius(12)
            .backgroundColor(this.coverFallbackBg)
            .justifyContent(FlexAlign.Center)
            .alignItems(HorizontalAlign.Center)
            .margin({ bottom: 12 })
          }

          Text(this.title)
            .fontSize(26)
            .fontWeight(FontWeight.Medium)
            .fontColor('#FFFFFF')
            .margin({ bottom: 4 })

          Text(this.subtitle)
            .fontSize(14)
            .fontWeight(FontWeight.Normal)
            .fontColor('#888888')
            .margin({ bottom: 8 })

          Row() {
            Text(this.description)
              .fontSize(12)
              .fontColor('#666666')
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })

            Image($rawfile('icon_search.svg'))
              .width(14)
              .height(14)
              .fillColor('#888888')
              .margin({ left: 4 })
          }
          .margin({ bottom: 12 })

          Row() {
            this.buildPill(this.pill1Icon, this.pill1Text)
            this.buildPill2()
            this.buildPill3()
          }
          .width('100%')
          .justifyContent(FlexAlign.SpaceEvenly)
          .padding({ left: 16, right: 16 })
        }
        .width('100%')
        .alignItems(HorizontalAlign.Center)
        .padding({ top: 10, bottom: 12 })
      }
      .width('100%')

      // ===== 播放操作栏 — 52vp =====
      Row() {
        Button() {
          Image($rawfile('icon_play.svg'))
            .width(16).height(16).fillColor('#FFFFFF')
        }
        .width(44).height(44).borderRadius(22)
        .backgroundColor('#EC4141')
        .margin({ right: 12 })
        .onClick(() => { this.onPlayAll() })

        Column() {
          Text('播放全部')
            .fontSize(16).fontWeight(FontWeight.Medium).fontColor('#FFFFFF')
            .margin({ bottom: 2 })
          Text(this.playBarSubtitle)
            .fontSize(12).fontColor('#888888')
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Image($rawfile('icon_download_bar.svg'))
          .width(20).height(20).fillColor('#FFFFFF').margin({ right: 14 })
        Image($rawfile('icon_sort.svg'))
          .width(20).height(20).fillColor('#FFFFFF')
      }
      .width('100%')
      .height(52)
      .padding({ left: 16, right: 16 })
      .alignItems(VerticalAlign.Center)
      .backgroundColor('rgba(18,18,18,0.5)')

      Divider().color('#222222').strokeWidth(0.5).margin({ left: 16, right: 16, top: 0, bottom: 0 })
    }
    .width('100%')
  }

  @Builder
  buildPill(icon: Resource, text: string) {
    Row() {
      Image(icon)
        .width(18).height(18).fillColor('#FFFFFF').margin({ right: 6 })
      Text(text)
        .fontSize(13).fontColor('#FFFFFF')
    }
    .height(36)
    .padding({ left: 12, right: 12 })
    .borderRadius(8)
    .backgroundColor('#1E1E1E')
    .opacity(0.9)
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  buildPill2() {
    Row() {
      Image(this.pill2Icon)
        .width(18).height(18).fillColor('#FFFFFF').margin({ right: 6 })
      Text(this.pill2Text)
        .fontSize(13).fontColor('#FFFFFF')
    }
    .height(36)
    .padding({ left: 12, right: 12 })
    .borderRadius(8)
    .backgroundColor('#1E1E1E')
    .opacity(0.9)
    .alignItems(VerticalAlign.Center)
    .onClick(() => this.onPill2Click())
  }

  @Builder
  buildPill3() {
    Row() {
      Image($rawfile(this.isPill3Active ? 'icon_heart_filled.svg' : 'icon_heart_outline.svg'))
        .width(18).height(18)
        .fillColor(this.isPill3Active ? '#EC4141' : '#FFFFFF')
        .margin({ right: 6 })
      Text(this.pill3Text)
        .fontSize(13)
        .fontColor(this.isPill3Active ? '#EC4141' : '#FFFFFF')
    }
    .height(36)
    .padding({ left: 12, right: 12 })
    .borderRadius(8)
    .backgroundColor('#1E1E1E')
    .opacity(0.9)
    .alignItems(VerticalAlign.Center)
    .onClick(() => this.onPill3Click())
  }
}

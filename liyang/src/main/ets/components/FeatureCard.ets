/**
 * FeatureCard — 首页功能卡片组件
 *
 * 固定宽 136vp，支持封面背景图（模糊暗化）+ 圆形图标 + 标题 + 副标题。
 */
import { CachedImage } from './CachedImage'

@Component
export struct FeatureCard {
  @Prop title: string = ''
  @Prop subtitle: string = ''
  @Prop bgColor: string = '#2E2E2E'
  @Prop icon: Resource = $rawfile('icon_music.svg')
  @Prop coverUrl: string = ''
  onCardClick: () => void = () => {}

  build() {
    Stack({ alignContent: Alignment.Center }) {
      if (this.coverUrl.length > 0) {
        CachedImage({
          url: this.coverUrl,
          imgWidth: '100%',
          imgHeight: '100%',
          imgRadius: 12,
          fallbackColor: '#2A2A2A'
        })
        .width('100%')
        .height('100%')
        .borderRadius(12)
        .blur(4)
        .brightness(0.35)
      }

      Column() {
        Column() {
          Image(this.icon)
            .width(28)
            .height(28)
            .fillColor('#FFFFFF')
        }
        .width(52)
        .height(52)
        .borderRadius(26)
        .backgroundColor(this.bgColor)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .margin({ bottom: 10 })

        Text(this.title)
          .fontSize(15)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .margin({ bottom: 4 })

        Text(this.subtitle)
          .fontSize(11)
          .fontColor('#999999')
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .width(136)
      .padding({ top: 16, bottom: 14, left: 12, right: 12 })
      .alignItems(HorizontalAlign.Center)
    }
    .width(136)
    .height(136)
    .borderRadius(12)
    .backgroundColor(this.coverUrl.length > 0 ? Color.Transparent : '#2A2A2A')
    .onClick(() => {
      this.onCardClick()
    })
  }
}

/**
 * FeatureCard — 首页功能卡片组件
 *
 * 用于首页横向滑动区域，展示每日推荐 / 漫游 / 雷达歌单等功能入口卡片。
 * 固定宽 136vp，包含圆形图标 + 标题 + 副标题，整体圆角卡片样式。
 */
@Component
export struct FeatureCard {
  @Prop title: string = ''
  @Prop subtitle: string = ''
  @Prop bgColor: string = '#2E2E2E'
  @Prop icon: Resource = $rawfile('icon_music.svg')
  onCardClick: () => void = () => {}

  build() {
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
    .borderRadius(12)
    .backgroundColor('#2A2A2A')
    .alignItems(HorizontalAlign.Center)
    .onClick(() => {
      this.onCardClick()
    })
  }
}

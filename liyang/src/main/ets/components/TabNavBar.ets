/**
 * TabNavBar — 通用 Tab 导航栏
 *
 * ☰ 左 · title 居中 · 🔍 ⋯ 右
 * transparent=true 时沉浸透明（我的页面），否则 #1A1A1A 不透明底。
 */
@Component
export struct TabNavBar {
  @Prop title: string = ''
  @Prop transparent: boolean = false
  @Prop hasBadge: boolean = false
  @Prop topPadding: number = 10
  onMenuClick: () => void = () => {}

  build() {
    Row() {
      if (this.hasBadge) {
        Stack() {
          Image($rawfile('icon_playlist.svg'))
            .width(22).height(22)
            .fillColor('#E6D5C0')
            .onClick(() => this.onMenuClick())

          Text('99+')
            .fontSize(7)
            .fontColor('#FFFFFF')
            .padding({ left: 3, right: 3, top: 1, bottom: 1 })
            .borderRadius(6)
            .backgroundColor('#EC4141')
            .position({ x: 14, y: 0 })
        }
        .width(26).height(26)
      } else {
        Image($rawfile('icon_playlist.svg'))
          .width(22).height(22)
          .fillColor('#E6D5C0')
          .onClick(() => this.onMenuClick())
      }

      Blank()

      Text(this.title)
        .fontSize(15)
        .fontWeight(FontWeight.Normal)
        .fontColor('#E6D5C0')

      Blank()

      Row() {
        Image($rawfile('icon_search.svg'))
          .width(20).height(20)
          .fillColor('#E6D5C0')
          .margin({ right: 18 })

        Row() {
          Column().width(3).height(3).borderRadius(1.5).backgroundColor('#E6D5C0')
          Column().width(3).height(3).borderRadius(1.5).backgroundColor('#E6D5C0').margin({ left: 4 })
          Column().width(3).height(3).borderRadius(1.5).backgroundColor('#E6D5C0').margin({ left: 4 })
        }
      }
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .height(44)
    .padding({ left: 20, right: 20, top: this.topPadding })
    .backgroundColor(this.transparent ? Color.Transparent : '#1A1A1A')
    .alignItems(VerticalAlign.Center)
  }
}

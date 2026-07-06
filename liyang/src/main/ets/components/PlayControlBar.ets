/**
 * PlayControlBar — 播放控制按钮组
 *
 * 纯 UI 组件，所有业务逻辑通过回调上抛。
 * 布局：Row 居中排列 — 上一首 / 播放暂停 / 下一首
 * 图标使用自定义 SVG，通过 fillColor 动态着色
 */
@Component
export struct PlayControlBar {
  @Prop isPlaying: boolean = false
  onTogglePlay: () => void = () => {}
  onNext: () => void = () => {}
  onPrevious: () => void = () => {}

  build() {
    Row() {
      // 上一首
      Button() {
        Image($rawfile('icon_previous.svg'))
          .width(24)
          .height(24)
          .fillColor('#FFFFFF')
      }
      .width(48)
      .height(48)
      .borderRadius(24)
      .backgroundColor('#2A2A2A')
      .onClick(() => {
        this.onPrevious()
      })

      Blank(32)

      // 播放 / 暂停
      Button() {
        if (this.isPlaying) {
          Image($rawfile('icon_pause.svg'))
            .width(28)
            .height(28)
            .fillColor('#FFFFFF')
        } else {
          Image($rawfile('icon_play.svg'))
            .width(28)
            .height(28)
            .fillColor('#FFFFFF')
        }
      }
      .width(56)
      .height(56)
      .borderRadius(28)
      .backgroundColor('#EC4141')
      .onClick(() => {
        this.onTogglePlay()
      })

      Blank(32)

      // 下一首
      Button() {
        Image($rawfile('icon_next.svg'))
          .width(24)
          .height(24)
          .fillColor('#FFFFFF')
      }
      .width(48)
      .height(48)
      .borderRadius(24)
      .backgroundColor('#2A2A2A')
      .onClick(() => {
        this.onNext()
      })
    }
    .width('100%')
    .justifyContent(FlexAlign.Center)
  }
}
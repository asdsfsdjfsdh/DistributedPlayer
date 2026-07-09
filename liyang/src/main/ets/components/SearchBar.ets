/**
 * SearchBar — 胶囊搜索栏组件
 *
 * 48px 高胶囊形搜索框，左侧搜索图标 + 中间输入区 + 右侧扫码图标。
 * readonly 模式时整条可点击，用于从首页跳转搜索页。
 */
@Component
export struct SearchBar {
  @Prop placeholder: string = '搜索'
  @Prop readonly: boolean = false
  @State inputText: string = ''
  onChange: (text: string) => void = () => {}
  onSearch: (keyword: string) => void = () => {}
  onScanClick: () => void = () => {}

  build() {
    Row() {
      Image($rawfile('icon_search.svg'))
        .width(20)
        .height(20)
        .fillColor('rgba(255,255,255,0.5)')

      if (this.readonly) {
        Text(this.placeholder)
          .fontSize(15)
          .fontColor('rgba(255,255,255,0.4)')
          .layoutWeight(1)
          .margin({ left: 10 })
      } else {
        TextInput({ text: this.inputText, placeholder: this.placeholder })
          .fontSize(15)
          .fontColor('#FFFFFF')
          .placeholderColor('rgba(255,255,255,0.4)')
          .backgroundColor(Color.Transparent)
          .borderRadius(0)
          .layoutWeight(1)
          .height(40)
          .padding(0)
          .margin({ left: 10, right: 10 })
          .onChange((value: string) => {
            this.inputText = value
            this.onChange(value)
          })
          .onSubmit(() => {
            this.onSearch(this.inputText.trim())
          })
      }

      if (!this.readonly) {
        Image($rawfile('icon_qr_scan.svg'))
          .width(20)
          .height(20)
          .fillColor('rgba(255,255,255,0.5)')
          .onClick(() => this.onScanClick())
      }
    }
    .width('100%')
    .height(40)
    .padding({ left: 14, right: 14 })
    .borderRadius(20)
    .backgroundColor('rgba(255,255,255,0.08)')
    .alignItems(VerticalAlign.Center)
    .onClick(() => {
      if (this.readonly) {
        this.onSearch('')
      }
    })
  }
}

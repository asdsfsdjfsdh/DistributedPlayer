import { router } from '@kit.ArkUI'
import { AuthService } from '../service/AuthService'
import { promptAction } from '@kit.ArkUI'

/**
 * 网易云风格页面颜色接口
 */
interface ColorPalette {
  BG_DARK: string
  BG_INPUT: string
  RED_PRIMARY: string
  RED_PRESSED: string
  TEXT_PRIMARY: string
  TEXT_SECONDARY: string
  TEXT_HINT: string
  BORDER_LIGHT: string
  WHITE: string
}

const COLORS: ColorPalette = {
  BG_DARK: '#1A1A1A',
  BG_INPUT: '#2E2E2E',
  RED_PRIMARY: '#EC4141',
  RED_PRESSED: '#C62F2F',
  TEXT_PRIMARY: '#FFFFFF',
  TEXT_SECONDARY: '#B3B3B3',
  TEXT_HINT: '#999999',
  BORDER_LIGHT: '#333333',
  WHITE: '#FFFFFF'
}

@Entry
@Component
struct LoginPage {
  @State email: string = ''
  @State password: string = ''
  @State showPassword: boolean = false
  @State isLoading: boolean = false

  build() {
    Column() {
      // 顶部品牌区域
      Column() {
        Text('🎵')
          .fontSize(48)
          .margin({ bottom: 16 })

        Text('鸿蒙悦音')
          .fontSize(28)
          .fontWeight(FontWeight.Bold)
          .fontColor(COLORS.TEXT_PRIMARY)
          .margin({ bottom: 8 })

        Text('你的私人音乐管家')
          .fontSize(14)
          .fontColor(COLORS.TEXT_SECONDARY)
      }
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
      .width('100%')
      .height('35%')

      // 输入表单区域
      Column() {
        Row() {
          TextInput({ placeholder: '请输入邮箱', text: this.email })
            .placeholderColor(COLORS.TEXT_HINT)
            .placeholderFont({ size: 14 })
            .fontColor(COLORS.TEXT_PRIMARY)
            .fontSize(14)
            .backgroundColor(Color.Transparent)
            .borderRadius(0)
            .type(InputType.Email)
            .layoutWeight(1)
            .height(48)
            .onChange((value: string) => {
              this.email = value
            })
        }
        .width('100%')
        .height(48)
        .backgroundColor(COLORS.BG_INPUT)
        .borderRadius(12)
        .padding({ left: 16, right: 16 })

        // 输入框间距
        Blank(16)

        Row() {
          TextInput({ placeholder: '请输入密码', text: this.password })
            .placeholderColor(COLORS.TEXT_HINT)
            .placeholderFont({ size: 14 })
            .fontColor(COLORS.TEXT_PRIMARY)
            .fontSize(14)
            .backgroundColor(Color.Transparent)
            .borderRadius(0)
            .type(this.showPassword ? InputType.Normal : InputType.Password)
            .layoutWeight(1)
            .height(48)
            .onChange((value: string) => {
              this.password = value
            })

          // 密码可见切换图标
          Text(this.showPassword ? '🙈' : '👁')
            .fontSize(18)
            .width(36)
            .height(36)
            .textAlign(TextAlign.Center)
            .onClick(() => {
              this.showPassword = !this.showPassword
            })
        }
        .width('100%')
        .height(48)
        .backgroundColor(COLORS.BG_INPUT)
        .borderRadius(12)
        .padding({ left: 16, right: 8 })

        // 登录按钮间距
        Blank(32)

        // 登录按钮
        Button('登  录')
          .width('100%')
          .height(48)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor(COLORS.WHITE)
          .backgroundColor(this.isLoading ? COLORS.RED_PRESSED : COLORS.RED_PRIMARY)
          .borderRadius(24)
          .enabled(!this.isLoading)
          .onClick(() => {
            this.handleLogin()
          })
      }
      .width('80%')
      .justifyContent(FlexAlign.Start)

      // 其他登录方式
      Column() {
        Blank(40)

        // 分割线 + 文字
        Row() {
          Divider()
            .strokeWidth(0.5)
            .color(COLORS.BORDER_LIGHT)
            .layoutWeight(1)

          Text('其他登录方式')
            .fontSize(12)
            .fontColor(COLORS.TEXT_HINT)
            .margin({ left: 12, right: 12 })

          Divider()
            .strokeWidth(0.5)
            .color(COLORS.BORDER_LIGHT)
            .layoutWeight(1)
        }
        .width('80%')
        .alignItems(VerticalAlign.Center)

        Blank(16)

        // 华为账号登录按钮（描边样式）
        Button('华为账号登录')
          .width('80%')
          .height(44)
          .fontSize(14)
          .fontColor(COLORS.RED_PRIMARY)
          .backgroundColor(Color.Transparent)
          .border({ width: 1, color: COLORS.RED_PRIMARY, style: BorderStyle.Solid })
          .borderRadius(22)
          .onClick(() => {
            promptAction.showToast({ message: '华为账号登录功能开发中' })
          })
      }
      .width('100%')
      .layoutWeight(1)
      .justifyContent(FlexAlign.Start)

      // 底部注册入口
      Row() {
        Text('没有账号？')
          .fontSize(13)
          .fontColor(COLORS.TEXT_HINT)

        Text('立即注册')
          .fontSize(13)
          .fontColor(COLORS.RED_PRIMARY)
          .onClick(() => {
            router.pushUrl({ url: 'pages/RegisterPage' })
          })
      }
      .justifyContent(FlexAlign.Center)
      .margin({ bottom: 40 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(COLORS.BG_DARK)
  }

  /**
   * 处理登录
   */
  private async handleLogin(): Promise<void> {
    // 前端校验
    if (this.email.trim().length === 0) {
      promptAction.showToast({ message: '请输入邮箱' })
      return
    }
    if (this.password.length === 0) {
      promptAction.showToast({ message: '请输入密码' })
      return
    }

    this.isLoading = true
    try {
      await AuthService.login(this.email.trim(), this.password)
      promptAction.showToast({ message: '登录成功' })
      // 返回上一页
      router.back()
    } catch (err) {
      const message = (err as Error).message || '登录失败，请重试'
      promptAction.showToast({ message: message })
    } finally {
      this.isLoading = false
    }
  }
}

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
  TEXT_HINT: string
  WHITE: string
}

const COLORS: ColorPalette = {
  BG_DARK: '#1A1A1A',
  BG_INPUT: '#2E2E2E',
  RED_PRIMARY: '#EC4141',
  RED_PRESSED: '#C62F2F',
  TEXT_PRIMARY: '#FFFFFF',
  TEXT_HINT: '#999999',
  WHITE: '#FFFFFF'
}

@Entry
@Component
struct RegisterPage {
  @State nickname: string = ''
  @State email: string = ''
  @State password: string = ''
  @State showPassword: boolean = false
  @State isLoading: boolean = false

  build() {
    Column() {
      // 顶部导航栏
      Row() {
        Text('← 返回')
          .fontSize(16)
          .fontColor(COLORS.TEXT_PRIMARY)
          .onClick(() => {
            router.back()
          })

        Blank()

        Text('注册')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(COLORS.TEXT_PRIMARY)

        // 占位保持标题居中
        Row()
          .width(60)
      }
      .width('100%')
      .height(56)
      .padding({ left: 16, right: 16 })
      .alignItems(VerticalAlign.Center)

      // 表单区域
      Column() {
        Blank(32)

        // 昵称输入框
        Row() {
          TextInput({ placeholder: '请输入昵称', text: this.nickname })
            .placeholderColor(COLORS.TEXT_HINT)
            .placeholderFont({ size: 14 })
            .fontColor(COLORS.TEXT_PRIMARY)
            .fontSize(14)
            .backgroundColor(Color.Transparent)
            .borderRadius(0)
            .type(InputType.Normal)
            .maxLength(50)
            .layoutWeight(1)
            .height(48)
            .onChange((value: string) => {
              this.nickname = value
            })
        }
        .width('100%')
        .height(48)
        .backgroundColor(COLORS.BG_INPUT)
        .borderRadius(12)
        .padding({ left: 16, right: 16 })

        Blank(16)

        // 邮箱输入框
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

        Blank(16)

        // 密码输入框
        Row() {
          TextInput({ placeholder: '请输入密码（6-32位）', text: this.password })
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

        Blank(32)

        // 注册按钮
        Button('注  册')
          .width('100%')
          .height(48)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor(COLORS.WHITE)
          .backgroundColor(this.isLoading ? COLORS.RED_PRESSED : COLORS.RED_PRIMARY)
          .borderRadius(24)
          .enabled(!this.isLoading)
          .onClick(() => {
            this.handleRegister()
          })
      }
      .width('80%')

      // 底部登录入口
      Row() {
        Text('已有账号？')
          .fontSize(13)
          .fontColor(COLORS.TEXT_HINT)

        Text('立即登录')
          .fontSize(13)
          .fontColor(COLORS.RED_PRIMARY)
          .onClick(() => {
            router.back()
          })
      }
      .justifyContent(FlexAlign.Center)
      .layoutWeight(1)
      .align(Alignment.Center)
      .margin({ bottom: 40 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(COLORS.BG_DARK)
  }

  /**
   * 处理注册
   */
  private async handleRegister(): Promise<void> {
    // 前端校验
    if (this.nickname.trim().length === 0) {
      promptAction.showToast({ message: '请输入昵称' })
      return
    }
    if (this.email.trim().length === 0) {
      promptAction.showToast({ message: '请输入邮箱' })
      return
    }
    // 简单邮箱格式校验
    if (!this.email.includes('@') || !this.email.includes('.')) {
      promptAction.showToast({ message: '邮箱格式不正确' })
      return
    }
    if (this.password.length < 6) {
      promptAction.showToast({ message: '密码长度至少6位' })
      return
    }
    if (this.password.length > 32) {
      promptAction.showToast({ message: '密码长度不能超过32位' })
      return
    }

    this.isLoading = true
    try {
      await AuthService.register(this.nickname.trim(), this.email.trim(), this.password)
      promptAction.showToast({ message: '注册成功' })
      // 注册成功自动登录，返回上一页
      router.back()
    } catch (err) {
      const message = (err as Error).message || '注册失败，请重试'
      promptAction.showToast({ message: message })
    } finally {
      this.isLoading = false
    }
  }
}

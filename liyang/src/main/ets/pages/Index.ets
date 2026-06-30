import { router } from '@kit.ArkUI'
import { AuthService } from '../service/AuthService'
import { promptAction } from '@kit.ArkUI'

/**
 * 网易云风格页面颜色接口
 */
interface ColorPalette {
  BG_DARK: string
  RED_PRIMARY: string
  TEXT_PRIMARY: string
  TEXT_SECONDARY: string
  TEXT_HINT: string
  WHITE: string
}

const COLORS: ColorPalette = {
  BG_DARK: '#1A1A1A',
  RED_PRIMARY: '#EC4141',
  TEXT_PRIMARY: '#FFFFFF',
  TEXT_SECONDARY: '#B3B3B3',
  TEXT_HINT: '#999999',
  WHITE: '#FFFFFF'
}

@Entry
@Component
struct Index {
  @State isLoggedIn: boolean = false
  @State nickname: string = ''
  @State isLoading: boolean = true

  aboutToAppear(): void {
    this.checkLoginStatus()
  }

  build() {
    Column() {
      if (this.isLoading) {
        // 加载中状态
        Column() {
          LoadingProgress()
            .color(COLORS.RED_PRIMARY)
            .width(36)
            .height(36)
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .backgroundColor(COLORS.BG_DARK)
      } else if (this.isLoggedIn) {
        // 已登录 — 显示主页
        this.buildHomePage()
      } else {
        // 未登录 — 显示欢迎页
        this.buildWelcomePage()
      }
    }
    .width('100%')
    .height('100%')
  }

  /**
   * 欢迎页（未登录状态）
   */
  @Builder
  buildWelcomePage() {
    Column() {
      // 顶部品牌区
      Column() {
        Text('🎵')
          .fontSize(56)
          .margin({ bottom: 16 })

        Text('鸿蒙悦音')
          .fontSize(32)
          .fontWeight(FontWeight.Bold)
          .fontColor(COLORS.TEXT_PRIMARY)
          .margin({ bottom: 8 })

        Text('发现音乐，随时随地')
          .fontSize(15)
          .fontColor(COLORS.TEXT_SECONDARY)
      }
      .width('100%')
      .height('45%')
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)

      // 操作按钮区
      Column() {
        Button('登  录')
          .width('70%')
          .height(48)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor(COLORS.WHITE)
          .backgroundColor(COLORS.RED_PRIMARY)
          .borderRadius(24)
          .onClick(() => {
            router.pushUrl({ url: 'pages/LoginPage' })
          })

        Blank(16)

        Text('立即注册')
          .fontSize(14)
          .fontColor(COLORS.RED_PRIMARY)
          .onClick(() => {
            router.pushUrl({ url: 'pages/RegisterPage' })
          })
      }
      .width('100%')
      .layoutWeight(1)
      .justifyContent(FlexAlign.Start)
      .alignItems(HorizontalAlign.Center)

      // 底部版本信息
      Text('版本 1.0.0')
        .fontSize(11)
        .fontColor(COLORS.TEXT_HINT)
        .margin({ bottom: 40 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(COLORS.BG_DARK)
  }

  /**
   * 主页（已登录状态）
   */
  @Builder
  buildHomePage() {
    Column() {
      Row() {
        Text(`你好，${this.nickname}`)
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(COLORS.TEXT_PRIMARY)

        Blank()

        Button('退出')
          .fontSize(13)
          .fontColor(COLORS.TEXT_HINT)
          .backgroundColor(Color.Transparent)
          .onClick(() => {
            this.handleLogout()
          })
      }
      .width('100%')
      .padding({ left: 24, right: 24, top: 48 })

      Column() {
        Text('🎵')
          .fontSize(64)
          .margin({ bottom: 16 })

        Text('欢迎来到鸿蒙悦音')
          .fontSize(22)
          .fontWeight(FontWeight.Bold)
          .fontColor(COLORS.TEXT_PRIMARY)
          .margin({ bottom: 8 })

        Text('更多功能即将上线...')
          .fontSize(14)
          .fontColor(COLORS.TEXT_SECONDARY)
      }
      .width('100%')
      .layoutWeight(1)
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(COLORS.BG_DARK)
  }

  /**
   * 检查登录状态
   */
  private async checkLoginStatus(): Promise<void> {
    try {
      const authData = await AuthService.restoreLogin()
      if (authData !== null) {
        this.isLoggedIn = true
        this.nickname = authData.nickname
      }
    } catch (err) {
      // 恢复失败，保持未登录状态
    } finally {
      this.isLoading = false
    }
  }

  /**
   * 退出登录
   */
  private async handleLogout(): Promise<void> {
    await AuthService.logout()
    this.isLoggedIn = false
    this.nickname = ''
    promptAction.showToast({ message: '已退出登录' })
  }
}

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

/**
 * 页面状态枚举
 */
enum PageState {
  WELCOME = 0,   // 初始欢迎页
  LOGIN = 1,     // 登录表单
  REGISTER = 2,  // 注册表单
  HOME = 3       // 已登录主页
}

@Entry
@Component
struct Index {
  // 页面状态
  @State pageState: PageState = PageState.WELCOME
  // 品牌区上移偏移量
  @State brandTranslateY: number = 0
  // 品牌区透明度（欢迎页按钮用）
  @State welcomeControlsOpacity: number = 1
  // 登录表单透明度
  @State loginFormOpacity: number = 0
  // 注册表单透明度
  @State registerFormOpacity: number = 0
  // 是否正在动画中
  @State isAnimating: boolean = false
  // 是否正在加载（检查登录态）
  @State isCheckingLogin: boolean = true

  // 表单字段
  @State loginEmail: string = ''
  @State loginPassword: string = ''
  @State loginShowPassword: boolean = false
  @State loginLoading: boolean = false

  @State regNickname: string = ''
  @State regEmail: string = ''
  @State regPassword: string = ''
  @State regShowPassword: boolean = false
  @State regLoading: boolean = false

  // 已登录用户信息
  @State nickname: string = ''

  aboutToAppear(): void {
    this.checkLoginStatus()
  }

  build() {
    Column() {
      if (this.isCheckingLogin) {
        // 加载中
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
      } else if (this.pageState === PageState.HOME) {
        this.buildHomePage()
      } else {
        this.buildAuthPage()
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(COLORS.BG_DARK)
  }

  /**
   * 认证页（WELCOME / LOGIN / REGISTER 共用的壳）
   */
  @Builder
  buildAuthPage() {
    Stack() {
      Column() {
        // 顶部品牌区（带动画偏移）
        this.buildBrandArea()

        // 表单区域
        Column() {
          // 欢迎页按钮区
          if (this.pageState === PageState.WELCOME) {
            this.buildWelcomeButtons()
          }

          // 登录表单
          if (this.pageState === PageState.LOGIN) {
            this.buildLoginForm()
          }

          // 注册表单
          if (this.pageState === PageState.REGISTER) {
            this.buildRegisterForm()
          }
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Start)
        .alignItems(HorizontalAlign.Center)

        // 底部链接
        if (this.pageState === PageState.WELCOME) {
          this.buildWelcomeFooter()
        }
      }
      .width('100%')
      .height('100%')
    }
  }

  /**
   * 品牌区：图标 + 标题 + 副标题（动画上移）
   */
  @Builder
  buildBrandArea() {
    Column() {
      Text('🎵')
        .fontSize(this.pageState === PageState.WELCOME ? 56 : 40)
        .animation({ duration: 350, curve: Curve.EaseOut })

      Text('鸿蒙悦音')
        .fontSize(this.pageState === PageState.WELCOME ? 32 : 24)
        .fontWeight(FontWeight.Bold)
        .fontColor(COLORS.TEXT_PRIMARY)
        .animation({ duration: 350, curve: Curve.EaseOut })

      if (this.pageState === PageState.WELCOME) {
        Text('发现音乐，随时随地')
          .fontSize(15)
          .fontColor(COLORS.TEXT_SECONDARY)
          .transition(
            TransitionEffect.OPACITY
              .animation({ duration: 200 })
          )
      }
    }
    .width('100%')
    .height(this.pageState === PageState.WELCOME ? '45%' : '28%')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .translate({ y: this.brandTranslateY })
    .animation({ duration: 380, curve: Curve.EaseOut })
  }

  /**
   * 欢迎页按钮区（消失动画）
   */
  @Builder
  buildWelcomeButtons() {
    Column() {
      Button('登  录')
        .width('70%')
        .height(48)
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor(COLORS.WHITE)
        .backgroundColor(COLORS.RED_PRIMARY)
        .borderRadius(24)
        .opacity(this.welcomeControlsOpacity)
        .animation({ duration: 250, curve: Curve.EaseIn })
        .onClick(() => {
          if (!this.isAnimating) {
            this.transitionToLogin()
          }
        })

      Blank(16)

      Text('立即注册')
        .fontSize(14)
        .fontColor(COLORS.RED_PRIMARY)
        .opacity(this.welcomeControlsOpacity)
        .animation({ duration: 250, curve: Curve.EaseIn })
        .onClick(() => {
          if (!this.isAnimating) {
            this.transitionToRegister()
          }
        })
    }
  }

  /**
   * 欢迎页底部版本信息
   */
  @Builder
  buildWelcomeFooter() {
    Text('版本 1.0.0')
      .fontSize(11)
      .fontColor(COLORS.TEXT_HINT)
      .margin({ bottom: 40 })
      .opacity(this.welcomeControlsOpacity)
  }

  /**
   * 登录表单（渐显 + 上移）
   */
  @Builder
  buildLoginForm() {
    Column() {
      // 邮箱输入框
      Row() {
        TextInput({ placeholder: '请输入邮箱', text: this.loginEmail })
          .placeholderColor(COLORS.TEXT_HINT)
          .placeholderFont({ size: 14 })
          .fontColor(COLORS.TEXT_PRIMARY)
          .fontSize(14)
          .backgroundColor(Color.Transparent)
          .type(InputType.Email)
          .layoutWeight(1)
          .height(48)
          .onChange((value: string) => {
            this.loginEmail = value
          })
      }
      .width('100%')
      .height(48)
      .backgroundColor(COLORS.BG_INPUT)
      .borderRadius(12)
      .padding({ left: 16, right: 16 })
      .opacity(this.loginFormOpacity)
      .translate({ y: this.loginFormOpacity < 1 ? 20 : 0 })
      .animation({ duration: 300, curve: Curve.EaseOut })

      Blank(16)

      // 密码输入框
      Row() {
        TextInput({ placeholder: '请输入密码', text: this.loginPassword })
          .placeholderColor(COLORS.TEXT_HINT)
          .placeholderFont({ size: 14 })
          .fontColor(COLORS.TEXT_PRIMARY)
          .fontSize(14)
          .backgroundColor(Color.Transparent)
          .type(this.loginShowPassword ? InputType.Normal : InputType.Password)
          .layoutWeight(1)
          .height(48)
          .onChange((value: string) => {
            this.loginPassword = value
          })

        Text(this.loginShowPassword ? '🙈' : '👁')
          .fontSize(18)
          .width(36)
          .height(36)
          .textAlign(TextAlign.Center)
          .onClick(() => {
            this.loginShowPassword = !this.loginShowPassword
          })
      }
      .width('100%')
      .height(48)
      .backgroundColor(COLORS.BG_INPUT)
      .borderRadius(12)
      .padding({ left: 16, right: 8 })
      .opacity(this.loginFormOpacity)
      .translate({ y: this.loginFormOpacity < 1 ? 20 : 0 })
      .animation({ duration: 340, curve: Curve.EaseOut })

      Blank(32)

      // 登录按钮
      Button('登  录')
        .width('100%')
        .height(48)
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor(COLORS.WHITE)
        .backgroundColor(this.loginLoading ? COLORS.RED_PRESSED : COLORS.RED_PRIMARY)
        .borderRadius(24)
        .enabled(!this.loginLoading)
        .opacity(this.loginFormOpacity)
        .animation({ duration: 380, curve: Curve.EaseOut })
        .onClick(() => {
          this.handleLogin()
        })

      Blank(24)

      // 切换注册 + 返回
      Row() {
        Text('← 返回')
          .fontSize(13)
          .fontColor(COLORS.TEXT_HINT)
          .onClick(() => {
            if (!this.isAnimating) {
              this.transitionToWelcome()
            }
          })

        Blank(24)

        Text('没有账号？立即注册')
          .fontSize(13)
          .fontColor(COLORS.RED_PRIMARY)
          .onClick(() => {
            if (!this.isAnimating) {
              this.transitionToRegister()
            }
          })
      }
      .opacity(this.loginFormOpacity)
      .animation({ duration: 400, curve: Curve.EaseOut })
    }
    .width('80%')
    .opacity(this.loginFormOpacity)
    .animation({ duration: 250, curve: Curve.EaseOut })
  }

  /**
   * 注册表单（渐显 + 上移）
   */
  @Builder
  buildRegisterForm() {
    Column() {
      // 昵称输入框
      Row() {
        TextInput({ placeholder: '请输入昵称', text: this.regNickname })
          .placeholderColor(COLORS.TEXT_HINT)
          .placeholderFont({ size: 14 })
          .fontColor(COLORS.TEXT_PRIMARY)
          .fontSize(14)
          .backgroundColor(Color.Transparent)
          .type(InputType.Normal)
          .maxLength(50)
          .layoutWeight(1)
          .height(48)
          .onChange((value: string) => {
            this.regNickname = value
          })
      }
      .width('100%')
      .height(48)
      .backgroundColor(COLORS.BG_INPUT)
      .borderRadius(12)
      .padding({ left: 16, right: 16 })
      .opacity(this.registerFormOpacity)
      .translate({ y: this.registerFormOpacity < 1 ? 20 : 0 })
      .animation({ duration: 300, curve: Curve.EaseOut })

      Blank(16)

      // 邮箱输入框
      Row() {
        TextInput({ placeholder: '请输入邮箱', text: this.regEmail })
          .placeholderColor(COLORS.TEXT_HINT)
          .placeholderFont({ size: 14 })
          .fontColor(COLORS.TEXT_PRIMARY)
          .fontSize(14)
          .backgroundColor(Color.Transparent)
          .type(InputType.Email)
          .layoutWeight(1)
          .height(48)
          .onChange((value: string) => {
            this.regEmail = value
          })
      }
      .width('100%')
      .height(48)
      .backgroundColor(COLORS.BG_INPUT)
      .borderRadius(12)
      .padding({ left: 16, right: 16 })
      .opacity(this.registerFormOpacity)
      .translate({ y: this.registerFormOpacity < 1 ? 20 : 0 })
      .animation({ duration: 330, curve: Curve.EaseOut })

      Blank(16)

      // 密码输入框
      Row() {
        TextInput({ placeholder: '请输入密码（6-32位）', text: this.regPassword })
          .placeholderColor(COLORS.TEXT_HINT)
          .placeholderFont({ size: 14 })
          .fontColor(COLORS.TEXT_PRIMARY)
          .fontSize(14)
          .backgroundColor(Color.Transparent)
          .type(this.regShowPassword ? InputType.Normal : InputType.Password)
          .layoutWeight(1)
          .height(48)
          .onChange((value: string) => {
            this.regPassword = value
          })

        Text(this.regShowPassword ? '🙈' : '👁')
          .fontSize(18)
          .width(36)
          .height(36)
          .textAlign(TextAlign.Center)
          .onClick(() => {
            this.regShowPassword = !this.regShowPassword
          })
      }
      .width('100%')
      .height(48)
      .backgroundColor(COLORS.BG_INPUT)
      .borderRadius(12)
      .padding({ left: 16, right: 8 })
      .opacity(this.registerFormOpacity)
      .translate({ y: this.registerFormOpacity < 1 ? 20 : 0 })
      .animation({ duration: 360, curve: Curve.EaseOut })

      Blank(32)

      // 注册按钮
      Button('注  册')
        .width('100%')
        .height(48)
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor(COLORS.WHITE)
        .backgroundColor(this.regLoading ? COLORS.RED_PRESSED : COLORS.RED_PRIMARY)
        .borderRadius(24)
        .enabled(!this.regLoading)
        .opacity(this.registerFormOpacity)
        .animation({ duration: 390, curve: Curve.EaseOut })
        .onClick(() => {
          this.handleRegister()
        })

      Blank(24)

      // 切换登录 + 返回
      Row() {
        Text('← 返回')
          .fontSize(13)
          .fontColor(COLORS.TEXT_HINT)
          .onClick(() => {
            if (!this.isAnimating) {
              this.transitionToWelcome()
            }
          })

        Blank(24)

        Text('已有账号？立即登录')
          .fontSize(13)
          .fontColor(COLORS.RED_PRIMARY)
          .onClick(() => {
            if (!this.isAnimating) {
              this.transitionToLogin()
            }
          })
      }
      .opacity(this.registerFormOpacity)
      .animation({ duration: 420, curve: Curve.EaseOut })
    }
    .width('80%')
    .opacity(this.registerFormOpacity)
    .animation({ duration: 250, curve: Curve.EaseOut })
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

  // ==================== 动画过渡方法 ====================

  /**
   * WELCOME → LOGIN
   * 1. 欢迎按钮消失（opacity 0）
   * 2. 品牌区上移 + 缩小
   * 3. 登录表单渐显
   */
  private transitionToLogin(): void {
    this.isAnimating = true
    this.welcomeControlsOpacity = 0
    this.brandTranslateY = -80

    setTimeout(() => {
      this.pageState = PageState.LOGIN
      animateTo({ duration: 400, curve: Curve.EaseOut }, () => {
        this.loginFormOpacity = 1
      })
      this.isAnimating = false
    }, 350)
  }

  /**
   * WELCOME → REGISTER
   * 同登录动画，切到注册表单
   */
  private transitionToRegister(): void {
    if (this.pageState === PageState.LOGIN) {
      // 从登录切换到注册
      this.isAnimating = true
      animateTo({ duration: 250, curve: Curve.EaseIn }, () => {
        this.loginFormOpacity = 0
      })
      setTimeout(() => {
        this.pageState = PageState.REGISTER
        animateTo({ duration: 350, curve: Curve.EaseOut }, () => {
          this.registerFormOpacity = 1
        })
        this.isAnimating = false
      }, 280)
      return
    }

    // 从欢迎页切换到注册
    this.isAnimating = true
    this.welcomeControlsOpacity = 0
    this.brandTranslateY = -80

    setTimeout(() => {
      this.pageState = PageState.REGISTER
      animateTo({ duration: 400, curve: Curve.EaseOut }, () => {
        this.registerFormOpacity = 1
      })
      this.isAnimating = false
    }, 350)
  }

  /**
   * LOGIN → WELCOME（返回欢迎页）
   */
  private transitionToWelcome(): void {
    this.isAnimating = true

    // 先隐藏当前表单
    const targetOpacity = this.pageState === PageState.LOGIN ? 'loginForm' : 'registerForm'
    animateTo({ duration: 200, curve: Curve.EaseIn }, () => {
      if (targetOpacity === 'loginForm') {
        this.loginFormOpacity = 0
      } else {
        this.registerFormOpacity = 0
      }
    })

    setTimeout(() => {
      this.pageState = PageState.WELCOME
      this.brandTranslateY = 0
      this.welcomeControlsOpacity = 1
      this.isAnimating = false
    }, 250)
  }

  // ==================== 业务逻辑 ====================

  /**
   * 检查登录状态
   */
  private async checkLoginStatus(): Promise<void> {
    try {
      const authData = await AuthService.restoreLogin()
      if (authData !== null) {
        this.pageState = PageState.HOME
        this.nickname = authData.nickname
      }
    } catch (err) {
      // 恢复失败，保持欢迎页
    } finally {
      this.isCheckingLogin = false
    }
  }

  /**
   * 处理登录
   */
  private async handleLogin(): Promise<void> {
    if (this.loginEmail.trim().length === 0) {
      promptAction.showToast({ message: '请输入邮箱' })
      return
    }
    if (this.loginPassword.length === 0) {
      promptAction.showToast({ message: '请输入密码' })
      return
    }

    this.loginLoading = true
    try {
      const result = await AuthService.login(this.loginEmail.trim(), this.loginPassword)
      this.nickname = result.nickname
      this.pageState = PageState.HOME
      promptAction.showToast({ message: '登录成功' })
    } catch (err) {
      promptAction.showToast({ message: (err as Error).message || '登录失败' })
    } finally {
      this.loginLoading = false
    }
  }

  /**
   * 处理注册
   */
  private async handleRegister(): Promise<void> {
    if (this.regNickname.trim().length === 0) {
      promptAction.showToast({ message: '请输入昵称' })
      return
    }
    if (this.regEmail.trim().length === 0) {
      promptAction.showToast({ message: '请输入邮箱' })
      return
    }
    if (!this.regEmail.includes('@') || !this.regEmail.includes('.')) {
      promptAction.showToast({ message: '邮箱格式不正确' })
      return
    }
    if (this.regPassword.length < 6) {
      promptAction.showToast({ message: '密码长度至少6位' })
      return
    }
    if (this.regPassword.length > 32) {
      promptAction.showToast({ message: '密码长度不能超过32位' })
      return
    }

    this.regLoading = true
    try {
      const result = await AuthService.register(
        this.regNickname.trim(), this.regEmail.trim(), this.regPassword
      )
      this.nickname = result.nickname
      this.pageState = PageState.HOME
      promptAction.showToast({ message: '注册成功' })
    } catch (err) {
      promptAction.showToast({ message: (err as Error).message || '注册失败' })
    } finally {
      this.regLoading = false
    }
  }

  /**
   * 退出登录
   */
  private async handleLogout(): Promise<void> {
    await AuthService.logout()
    this.pageState = PageState.WELCOME
    this.nickname = ''
    // 重置表单
    this.loginEmail = ''
    this.loginPassword = ''
    this.regNickname = ''
    this.regEmail = ''
    this.regPassword = ''
    promptAction.showToast({ message: '已退出登录' })
  }
}

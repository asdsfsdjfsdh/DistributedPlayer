import { AuthService } from '../service/AuthService'
import { promptAction } from '@kit.ArkUI'
import { hilog } from '@kit.PerformanceAnalysisKit'
import { LoginDialog } from '../components/LoginDialog'

const DOMAIN = 0x0003
const TAG = 'Index'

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
  WELCOME = 0,
  LOGIN = 1,
  REGISTER = 2,
  HOME = 3
}

@Entry
@Component
struct Index {
  // 页面状态
  @State pageState: PageState = PageState.WELCOME
  // 品牌区高度百分比（welcome=42% 偏上，login=30% 顶部1/3）
  @State brandHeight: string = '42%'
  // 欢迎控件透明度
  @State welcomeControlsOpacity: number = 1
  // 登录表单透明度
  @State loginFormOpacity: number = 0
  // 注册表单透明度
  @State registerFormOpacity: number = 0
  // 是否正在动画中

  // 是否正在检查登录态
  @State isCheckingLogin: boolean = true

  // 表单字段
  @State loginAccount: string = ''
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

  // 华为授权登录
  @State huaweiLoading: boolean = false
  loginDialogController: CustomDialogController = new CustomDialogController({
    builder: LoginDialog({
      onLoginSuccess: () => {
        this.onHuaweiLoginSuccess()
      }
    }),
    autoCancel: true,
    alignment: DialogAlignment.Center,
    customStyle: true,
    cancel: () => {
      this.huaweiLoading = false
    }
  })

  aboutToAppear(): void {
    this.checkLoginStatus()
  }

  build() {
    Column() {
      if (this.isCheckingLogin) {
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
   * 认证页（WELCOME / LOGIN / REGISTER 三个状态）
   * 布局结构：
   *   ├── 品牌区（固定高度，动画变化：42%→30%）
   *   └── 内容区（layoutWeight 撑满剩余空间）
   */
  @Builder
  buildAuthPage() {
    Column() {
      this.buildBrandArea()
      this.buildContentArea()
    }
    .width('100%')
    .height('100%')
  }

  /**
   * 品牌区：图标 + 标题 + 副标题
   * 欢迎态：高度 42%（内容在偏上位置），icon 72fp / title 38fp
   * 表单态：高度 30%（顶部三分之一），icon 48fp / title 24fp
   */
  @Builder
  buildBrandArea() {
    Column() {
      Blank()
      Blank()

      Text('🎵')
        .fontSize(this.pageState === PageState.WELCOME ? 72 : 48)
        .margin({ bottom: this.pageState === PageState.WELCOME ? 20 : 12 })
        .animation({ duration: 380, curve: Curve.EaseOut })

      Text('鸿蒙悦音')
        .fontSize(this.pageState === PageState.WELCOME ? 38 : 24)
        .fontWeight(FontWeight.Bold)
        .fontColor(COLORS.TEXT_PRIMARY)
        .margin({ bottom: this.pageState === PageState.WELCOME ? 10 : 4 })
        .animation({ duration: 380, curve: Curve.EaseOut })

      if (this.pageState === PageState.WELCOME) {
        Text('发现音乐，随时随地')
          .fontSize(16)
          .fontColor(COLORS.TEXT_SECONDARY)
          .transition(TransitionEffect.OPACITY.animation({ duration: 200 }))
      }
    }
    .width('100%')
    .height(this.brandHeight)
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .animation({ duration: 400, curve: Curve.EaseOut })
  }

  /**
   * 内容区（品牌区下方剩余空间）
   * 欢迎态：SpaceBetween（按钮居中偏上 + 版本号底部）
   * 表单态：Center（表单居中）
   */
  @Builder
  buildContentArea() {
    Column() {
      if (this.pageState === PageState.WELCOME) {
        this.buildWelcomeContent()
      } else if (this.pageState === PageState.LOGIN) {
        this.buildLoginForm()
      } else if (this.pageState === PageState.REGISTER) {
        this.buildRegisterForm()
      }
    }
    .width('100%')
    .layoutWeight(1)
    .justifyContent(
      this.pageState === PageState.WELCOME ? FlexAlign.SpaceBetween : FlexAlign.Center
    )
    .alignItems(HorizontalAlign.Center)
  }

  /**
   * 欢迎内容区：登录按钮 + 注册链接（中间位置）+ 版本号（底部）
   */
  @Builder
  buildWelcomeContent() {
    Column() {
      // 占位，把按钮推到中间偏上位置
      Blank()
    }
    .height('30%')

    Column() {
      Button('登  录')
        .width('70%')
        .height(52)
        .fontSize(17)
        .fontWeight(FontWeight.Medium)
        .fontColor(COLORS.WHITE)
        .backgroundColor(COLORS.RED_PRIMARY)
        .borderRadius(26)
        .opacity(this.welcomeControlsOpacity)
        .animation({ duration: 250, curve: Curve.EaseIn })
        .onClick(() => {
          this.transitionToLogin()
        })

      Blank(20)

      Text('立即注册')
        .fontSize(15)
        .fontColor(COLORS.RED_PRIMARY)
        .opacity(this.welcomeControlsOpacity)
        .animation({ duration: 250, curve: Curve.EaseIn })
        .onClick(() => {
          this.transitionToRegister()
        })

      Blank(32)

      // 华为账号登录按钮
      Button('华为账号登录')
        .fontSize(15)
        .fontColor(COLORS.RED_PRIMARY)
        .backgroundColor(Color.Transparent)
        .border({ width: 1.5, color: COLORS.RED_PRIMARY, style: BorderStyle.Solid })
        .borderRadius(26)
        .width('70%')
        .height(48)
        .enabled(!this.huaweiLoading)
        .opacity(this.welcomeControlsOpacity)
        .animation({ duration: 250, curve: Curve.EaseIn })
        .onClick(() => {
          this.handleHuaweiLogin()
        })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Center)

    Column() {
      // 占位撑开上下间距
      Blank()

      Text('版本 1.0.0')
        .fontSize(11)
        .fontColor(COLORS.TEXT_HINT)
        .margin({ bottom: 40 })
        .opacity(this.welcomeControlsOpacity)
    }
  }

  /**
   * 登录表单（居中）
   */
  @Builder
  buildLoginForm() {
    Column() {
      // 邮箱/用户名输入框
      Row() {
        TextInput({ placeholder: '邮箱/用户名', text: this.loginAccount })
          .placeholderColor(COLORS.TEXT_HINT)
          .placeholderFont({ size: 15 })
          .fontColor(COLORS.TEXT_PRIMARY)
          .fontSize(15)
          .backgroundColor(Color.Transparent)
          .type(InputType.Normal)
          .layoutWeight(1)
          .height(50)
          .onChange((value: string) => {
            this.loginAccount = value
          })
      }
      .width('100%')
      .height(50)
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
          .placeholderFont({ size: 15 })
          .fontColor(COLORS.TEXT_PRIMARY)
          .fontSize(15)
          .backgroundColor(Color.Transparent)
          .type(this.loginShowPassword ? InputType.Normal : InputType.Password)
          .layoutWeight(1)
          .height(50)
          .onChange((value: string) => {
            this.loginPassword = value
          })

        Text(this.loginShowPassword ? '🙈' : '👁')
          .fontSize(18)
          .width(40)
          .height(40)
          .textAlign(TextAlign.Center)
          .onClick(() => {
            this.loginShowPassword = !this.loginShowPassword
          })
      }
      .width('100%')
      .height(50)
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
        .height(50)
        .fontSize(17)
        .fontWeight(FontWeight.Medium)
        .fontColor(COLORS.WHITE)
        .backgroundColor(this.loginLoading ? COLORS.RED_PRESSED : COLORS.RED_PRIMARY)
        .borderRadius(25)
        .enabled(!this.loginLoading)
        .opacity(this.loginFormOpacity)
        .animation({ duration: 380, curve: Curve.EaseOut })
        .onClick(() => {
          this.handleLogin()
        })

      Blank(28)

      // 其他登录方式分隔线
      Row() {
        Divider().color(COLORS.BORDER_LIGHT).layoutWeight(1).height(1)
        Text('  其他登录方式  ')
          .fontSize(12)
          .fontColor(COLORS.TEXT_HINT)
        Divider().color(COLORS.BORDER_LIGHT).layoutWeight(1).height(1)
      }
      .width('100%')
      .opacity(this.loginFormOpacity)
      .animation({ duration: 390, curve: Curve.EaseOut })

      Blank(20)

      // 华为账号登录按钮
      Button('华为账号登录')
        .fontSize(15)
        .fontColor(COLORS.RED_PRIMARY)
        .backgroundColor(Color.Transparent)
        .border({ width: 1.5, color: COLORS.RED_PRIMARY, style: BorderStyle.Solid })
        .borderRadius(25)
        .width('100%')
        .height(48)
        .enabled(!this.huaweiLoading)
        .opacity(this.loginFormOpacity)
        .animation({ duration: 400, curve: Curve.EaseOut })
        .onClick(() => {
          this.handleHuaweiLogin()
        })

      Blank(28)

      // 底部链接（登录页）
      Row() {
        Text('← 返回')
          .fontSize(13)
          .fontColor(COLORS.TEXT_HINT)
          .onClick(() => {
            this.transitionToWelcome()
          })

        Blank(28)

        Text('没有账号？立即注册')
          .fontSize(13)
          .fontColor(COLORS.RED_PRIMARY)
          .onClick(() => {
            this.transitionToRegister()
          })
      }
      .opacity(this.loginFormOpacity)
      .animation({ duration: 420, curve: Curve.EaseOut })
    }
    .width('82%')
    .opacity(this.loginFormOpacity)
    .animation({ duration: 250, curve: Curve.EaseOut })
  }

  /**
   * 注册表单（居中）
   */
  @Builder
  buildRegisterForm() {
    Column() {
      // 昵称输入框
      Row() {
        TextInput({ placeholder: '请输入昵称', text: this.regNickname })
          .placeholderColor(COLORS.TEXT_HINT)
          .placeholderFont({ size: 15 })
          .fontColor(COLORS.TEXT_PRIMARY)
          .fontSize(15)
          .backgroundColor(Color.Transparent)
          .type(InputType.Normal)
          .maxLength(50)
          .layoutWeight(1)
          .height(50)
          .onChange((value: string) => {
            this.regNickname = value
          })
      }
      .width('100%')
      .height(50)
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
          .placeholderFont({ size: 15 })
          .fontColor(COLORS.TEXT_PRIMARY)
          .fontSize(15)
          .backgroundColor(Color.Transparent)
          .type(InputType.Email)
          .layoutWeight(1)
          .height(50)
          .onChange((value: string) => {
            this.regEmail = value
          })
      }
      .width('100%')
      .height(50)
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
          .placeholderFont({ size: 15 })
          .fontColor(COLORS.TEXT_PRIMARY)
          .fontSize(15)
          .backgroundColor(Color.Transparent)
          .type(this.regShowPassword ? InputType.Normal : InputType.Password)
          .layoutWeight(1)
          .height(50)
          .onChange((value: string) => {
            this.regPassword = value
          })

        Text(this.regShowPassword ? '🙈' : '👁')
          .fontSize(18)
          .width(40)
          .height(40)
          .textAlign(TextAlign.Center)
          .onClick(() => {
            this.regShowPassword = !this.regShowPassword
          })
      }
      .width('100%')
      .height(50)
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
        .height(50)
        .fontSize(17)
        .fontWeight(FontWeight.Medium)
        .fontColor(COLORS.WHITE)
        .backgroundColor(this.regLoading ? COLORS.RED_PRESSED : COLORS.RED_PRIMARY)
        .borderRadius(25)
        .enabled(!this.regLoading)
        .opacity(this.registerFormOpacity)
        .animation({ duration: 390, curve: Curve.EaseOut })
        .onClick(() => {
          this.handleRegister()
        })

      Blank(28)

      // 底部链接
      Row() {
        Text('← 返回')
          .fontSize(13)
          .fontColor(COLORS.TEXT_HINT)
          .onClick(() => {
            this.transitionToWelcome()
          })

        Blank(28)

        Text('已有账号？立即登录')
          .fontSize(13)
          .fontColor(COLORS.RED_PRIMARY)
          .onClick(() => {
            this.transitionToLogin()
          })
      }
      .opacity(this.registerFormOpacity)
      .animation({ duration: 420, curve: Curve.EaseOut })
    }
    .width('82%')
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

  // ==================== 动画过渡 ====================

  /**
   * WELCOME → LOGIN
   */
  private transitionToLogin(): void {
    animateTo({ duration: 400, curve: Curve.EaseOut }, () => {
      this.welcomeControlsOpacity = 0
      this.brandHeight = '30%'
      this.pageState = PageState.LOGIN
      this.loginFormOpacity = 1
    })
  }

  /**
   * WELCOME → REGISTER 或 LOGIN → REGISTER
   */
  private transitionToRegister(): void {
    if (this.pageState === PageState.REGISTER) {
      return
    }

    animateTo({ duration: 400, curve: Curve.EaseOut }, () => {
      if (this.pageState === PageState.WELCOME) {
        this.welcomeControlsOpacity = 0
        this.brandHeight = '30%'
      }
      if (this.pageState === PageState.LOGIN) {
        this.loginFormOpacity = 0
      }
      this.pageState = PageState.REGISTER
      this.registerFormOpacity = 1
    })
  }

  /**
   * LOGIN/REGISTER → WELCOME
   */
  private transitionToWelcome(): void {
    animateTo({ duration: 400, curve: Curve.EaseOut }, () => {
      if (this.pageState === PageState.LOGIN) {
        this.loginFormOpacity = 0
      } else {
        this.registerFormOpacity = 0
      }
      this.pageState = PageState.WELCOME
      this.brandHeight = '42%'
      this.welcomeControlsOpacity = 1
    })
  }

  // ==================== 业务逻辑 ====================

  private async checkLoginStatus(): Promise<void> {
    try {
      const authData = await AuthService.restoreLogin()
      if (authData !== null) {
        this.pageState = PageState.HOME
        this.nickname = authData.nickname
      }
    } catch (err) {
      hilog.warn(DOMAIN, TAG, '启动登录检查失败: %{public}s', (err as Error).message)
    } finally {
      this.isCheckingLogin = false
    }
  }

  private async handleLogin(): Promise<void> {
    if (this.loginAccount.trim().length === 0) {
      promptAction.showToast({ message: '请输入邮箱或用户名' })
      return
    }
    if (this.loginPassword.length === 0) {
      promptAction.showToast({ message: '请输入密码' })
      return
    }

    this.loginLoading = true
    try {
      const result = await AuthService.login(this.loginAccount.trim(), this.loginPassword)
      this.nickname = result.nickname
      this.pageState = PageState.HOME
      promptAction.showToast({ message: '登录成功' })
    } catch (err) {
      hilog.error(DOMAIN, TAG, '登录失败: %{public}s', (err as Error).message)
      promptAction.showToast({ message: '登录失败，请检查网络' })
    } finally {
      this.loginLoading = false
    }
  }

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
      hilog.error(DOMAIN, TAG, '注册失败: %{public}s', (err as Error).message)
      promptAction.showToast({ message: '注册失败，请检查网络' })
    } finally {
      this.regLoading = false
    }
  }

  private async handleLogout(): Promise<void> {
    await AuthService.logout()
    this.pageState = PageState.WELCOME
    this.brandHeight = '42%'
    this.welcomeControlsOpacity = 1
    this.loginFormOpacity = 0
    this.registerFormOpacity = 0
    this.nickname = ''
    this.loginAccount = ''
    this.loginPassword = ''
    this.regNickname = ''
    this.regEmail = ''
    this.regPassword = ''
    promptAction.showToast({ message: '已退出登录' })
  }

  /**
   * 打开华为账号授权弹窗
   */
  private handleHuaweiLogin(): void {
    this.huaweiLoading = true
    this.loginDialogController.open()
  }

  /**
   * 华为账号登录成功回调
   */
  private async onHuaweiLoginSuccess(): Promise<void> {
    this.huaweiLoading = false
    try {
      const authData = await AuthService.restoreLogin()
      if (authData !== null) {
        this.nickname = authData.nickname
        this.pageState = PageState.HOME
        promptAction.showToast({ message: '华为账号登录成功' })
      }
    } catch (err) {
      hilog.error(DOMAIN, TAG, '华为登录后获取用户信息失败: %{public}s', (err as Error).message)
      promptAction.showToast({ message: '获取用户信息失败' })
    }
  }
}

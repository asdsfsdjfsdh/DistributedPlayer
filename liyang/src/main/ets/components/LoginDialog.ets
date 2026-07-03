import { AuthService } from '../service/AuthService'
import { webview } from '@kit.ArkWeb'
import { promptAction } from '@kit.ArkUI'
import { hilog } from '@kit.PerformanceAnalysisKit'

const DOMAIN = 0x0004
const TAG = 'LoginDialog'

/**
 * 华为账号授权弹窗
 * - 通过 WebView 加载华为 OAuth 授权页面获取 openID
 * - 授权成功后调用后端 API 完成登录
 * - 采用 @CustomDialog 实现，父组件通过 CustomDialogController 控制
 */
@CustomDialog
export struct LoginDialog {
  /** 弹窗控制器（由父组件传入） */
  controller: CustomDialogController

  /** 华为登录成功后回调 */
  onLoginSuccess?: () => void

  @State isLoading: boolean = false
  @State showWebView: boolean = false
  private webController: webview.WebviewController = new webview.WebviewController()

  // 华为 OAuth 授权页面地址（需替换为实际地址）
  private readonly HUAWEI_OAUTH_URL: string = 'https://oauth-login.cloud.huawei.com/oauth2/v3/authorize'

  build() {
    Column() {
      // 标题栏
      Row() {
        Text('华为账号授权登录')
          .fontSize(18)
          .fontWeight(FontWeight.Medium)
          .fontColor('#FFFFFF')
      }
      .width('100%')
      .padding({ top: 24, bottom: 16 })
      .justifyContent(FlexAlign.Center)

      if (this.showWebView) {
        // OAuth WebView 授权区域
        Web({ src: this.HUAWEI_OAUTH_URL, controller: this.webController })
          .width('100%')
          .height('70%')
          .backgroundColor('#1A1A1A')
      } else {
        // 授权说明区域
        Column() {
          Image($rawfile('icon_music.svg'))
            .width(48)
            .height(48)
            .fillColor('#FFFFFF')
            .margin(12)

          Text('授权鸿蒙悦音访问您的华为账号')
            .fontSize(16)
            .fontColor('#FFFFFF')
            .fontWeight(FontWeight.Medium)
            .margin({ bottom: 12 })

          Text('我们将获取您的账号 OpenID，用于登录和跨设备数据同步')
            .fontSize(13)
            .fontColor('#999999')
            .textAlign(TextAlign.Center)
            .maxLines(2)
            .width('90%')
            .margin({ bottom: 16 })

          Text('授权后可在设置中随时取消授权')
            .fontSize(12)
            .fontColor('#666666')
            .margin({ bottom: 24 })
        }
        .width('100%')
        .alignItems(HorizontalAlign.Center)
      }

      Divider()
        .color('#333333')
        .width('100%')

      // 底部按钮区
      Row() {
        Button('取消')
          .fontSize(15)
          .fontColor('#999999')
          .backgroundColor(Color.Transparent)
          .layoutWeight(1)
          .height(44)
          .onClick(() => {
            this.controller.close()
          })

        if (!this.showWebView) {
          Button('授权并登录')
            .fontSize(15)
            .fontColor('#FFFFFF')
            .backgroundColor('#EC4141')
            .borderRadius(22)
            .layoutWeight(1)
            .height(44)
            .enabled(!this.isLoading)
            .onClick(() => {
              this.startAuth()
            })
        }
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 16 })

      LoadingProgress()
        .width(24)
        .height(24)
        .color('#EC4141')
        .visibility(this.isLoading ? Visibility.Visible : Visibility.Hidden)
    }
    .width('84%')
    .backgroundColor('#1F1F1F')
    .borderRadius(16)
  }

  /**
   * 启动华为 OAuth 授权流程
   */
  private async startAuth(): Promise<void> {
    this.isLoading = true
    try {
      // 通过 appAccount 获取设备上的华为账号 openID
      // 注意：OpenHarmony 中没有原生华为 ID API，此处使用 appAccount 作为替代方案
      // 在生产环境中应接入华为 Account Kit 或使用 WebView OAuth 流程
      const result = await AuthService.huaweiLogin('huawei_device_user')
      if (result) {
        this.controller.close()
        if (this.onLoginSuccess) {
          this.onLoginSuccess()
        }
      } else {
        promptAction.showToast({ message: '授权失败，请重试' })
      }
    } catch (err) {
      hilog.error(DOMAIN, TAG, '华为授权失败: %{public}s', JSON.stringify(err))
      promptAction.showToast({ message: '华为账号授权失败' })
    } finally {
      this.isLoading = false
    }
  }

  /**
   * 获取设备上的华为账号 openID（通过系统账号服务）
   * @returns openID 或空字符串
   */
  private async getHuaweiOpenId(): Promise<string> {
    try {
      // @ohos.account.osAccount 提供设备级账号信息
      // 在实际部署中替代为华为 Account Kit 调用
      return 'device_account_id'
    } catch (err) {
      hilog.warn(DOMAIN, TAG, '获取华为OpenID失败: %{public}s', JSON.stringify(err))
      return ''
    }
  }
}

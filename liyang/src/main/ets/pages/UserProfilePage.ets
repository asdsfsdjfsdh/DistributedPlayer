/**
 * UserProfilePage — 个人中心编辑页
 *
 * 头像展示 + 昵称编辑 + 邮箱展示 + 主题切换 + 保存 + 退出登录
 */
import { NetworkService, UserProfileApiData } from '../service/NetworkService'
import { AuthService } from '../service/AuthService'
import { CachedImage } from '../components/CachedImage'
import { MiniPlayerBar } from '../components/MiniPlayerBar'
import { PlaylistDrawer } from '../components/PlaylistDrawer'
import { promptAction } from '@kit.ArkUI'
import { hilog } from '@kit.PerformanceAnalysisKit'

const DOMAIN = 0x0012
const TAG = 'UserProfilePage'

@Component
export struct UserProfilePage {
  pathStack: NavPathStack = new NavPathStack()
  @State profile: UserProfileApiData | null = null
  @State nickname: string = ''
  @State avatarUrl: string = ''
  @State theme: number = 0
  @State loading: boolean = true
  @State saving: boolean = false
  @State playlistDrawerVisible: boolean = false
  @State showNicknameDialog: boolean = false
  @State nicknameInput: string = ''

  aboutToAppear(): void { this.loadProfile() }

  private async loadProfile(): Promise<void> {
    this.loading = true
    try {
      const resp = await NetworkService.getMyProfile()
      if (resp && resp.code === 200 && resp.data) {
        this.profile = resp.data
        this.nickname = resp.data.nickname || ''
        this.avatarUrl = resp.data.avatarUrl || ''
        this.theme = resp.data.theme ?? 0
      }
    } catch (e) { hilog.warn(DOMAIN, TAG, 'loadProfile failed') }
    finally { this.loading = false }
  }

  private async saveProfile(): Promise<void> {
    this.saving = true
    try {
      const resp = await NetworkService.updateProfile(this.nickname, this.avatarUrl, this.theme)
      if (resp && resp.code === 200) {
        promptAction.showToast({ message: '保存成功' })
      } else {
        promptAction.showToast({ message: '保存失败' })
      }
    } catch (e) { promptAction.showToast({ message: '保存失败，请检查网络' }) }
    finally { this.saving = false }
  }

  private async handleLogout(): Promise<void> {
    await AuthService.logout()
    this.pathStack.clear()
    promptAction.showToast({ message: '已退出登录' })
  }

  private themeLabel(): string { return this.theme === 0 ? '浅色' : '深色' }

  @Builder
  buildProfileContent() {
    Column() {
      Scroll() {
        Column() {
          Blank(56)

          Row() {
            Image($rawfile('icon_arrow_left.svg')).width(22).height(22).fillColor('#FFFFFF')
              .onClick(() => { this.pathStack.pop() })
            Text('个人中心').fontSize(18).fontWeight(FontWeight.Bold).fontColor('#FFFFFF')
              .layoutWeight(1).textAlign(TextAlign.Center)
            Blank().width(22)
          }.width('100%').height(56).padding({ left: 16, right: 16 }).alignItems(VerticalAlign.Center)

          Column() {
            Stack({ alignContent: Alignment.BottomEnd }) {
              if (this.avatarUrl.length > 0) {
                CachedImage({ url: this.avatarUrl, imgWidth: 80, imgHeight: 80, imgRadius: 40, fallbackColor: '#D4885A' })
              } else {
                Column() {
                  Image($rawfile('icon_avatar.svg')).width(36).height(36).fillColor('#FFFFFF')
                }
                .width(80).height(80).borderRadius(40).backgroundColor('#D4885A')
                .justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
              }
              Image($rawfile('icon_edit.svg')).width(22).height(22).fillColor('#D4AF37')
                .backgroundColor('#333333').borderRadius(11).padding(4)
                .margin({ right: -4, bottom: -4 })
            }
            .margin({ top: 32, bottom: 8 })
            .onClick(() => promptAction.showToast({ message: '头像更换即将上线' }))

            Text('点击更换头像').fontSize(12).fontColor('#888888').margin({ bottom: 32 })
          }.width('100%').alignItems(HorizontalAlign.Center)

          Divider().color('#333333').strokeWidth(0.5).margin({ left: 16, right: 16 })

          Row() {
            Text('昵称').fontSize(15).fontColor('#FFFFFF')
            Blank()
            Text(this.nickname || '未设置').fontSize(15).fontColor('#999999')
            Image($rawfile('icon_arrow_left.svg')).width(16).height(16).fillColor('#666666')
              .rotate({ angle: 180 }).margin({ left: 8 })
          }
          .width('100%').height(52).padding({ left: 16, right: 16 }).alignItems(VerticalAlign.Center)
          .onClick(() => {
            this.nicknameInput = this.nickname
            this.showNicknameDialog = true
          })

          Divider().color('#333333').strokeWidth(0.5).margin({ left: 16, right: 16 })

          Row() {
            Text('邮箱').fontSize(15).fontColor('#FFFFFF')
            Blank()
            Text(this.profile?.email || '未绑定').fontSize(15).fontColor('#555555')
          }
          .width('100%').height(52).padding({ left: 16, right: 16 }).alignItems(VerticalAlign.Center)

          Divider().color('#333333').strokeWidth(0.5).margin({ left: 16, right: 16 })

          Row() {
            Text('主题').fontSize(15).fontColor('#FFFFFF')
            Blank()
            Text('浅色').fontSize(14).fontColor('#D4AF37').opacity(this.theme === 0 ? 1 : 0.4)
              .onClick(() => { this.theme = 0 })
            Toggle({ type: ToggleType.Switch, isOn: this.theme === 1 })
              .selectedColor('#D4AF37')
              .margin({ left: 12, right: 12 })
              .onChange((isOn: boolean) => { this.theme = isOn ? 1 : 0 })
            Text('深色').fontSize(14).fontColor('#D4AF37').opacity(this.theme === 1 ? 1 : 0.4)
              .onClick(() => { this.theme = 1 })
          }
          .width('100%').height(52).padding({ left: 16, right: 16 }).alignItems(VerticalAlign.Center)

          Button(this.saving ? '保存中...' : '保存修改')
            .width('100%').height(46)
            .fontSize(16).fontColor('#121212')
            .backgroundColor('#D4AF37')
            .borderRadius(23)
            .margin({ left: 16, right: 16, top: 32, bottom: 24 })
            .enabled(!this.saving)
            .onClick(() => { this.saveProfile() })

          Divider().color('#333333').strokeWidth(0.5).margin({ left: 16, right: 16 })

          Column() {
            Text('账号安全').fontSize(14).fontColor('#888888').margin({ bottom: 12 })

            Row() {
              Text('修改密码').fontSize(15).fontColor('#FFFFFF')
              Blank()
              Image($rawfile('icon_arrow_left.svg')).width(16).height(16).fillColor('#666666').rotate({ angle: 180 })
            }
            .width('100%').height(48).padding({ left: 16, right: 16 }).alignItems(VerticalAlign.Center)
            .onClick(() => promptAction.showToast({ message: '修改密码即将上线' }))

            Divider().color('#333333').strokeWidth(0.5).margin({ left: 16, right: 16 })

            Row() {
              Text('退出登录').fontSize(15).fontColor('#FF4444')
              Blank()
            }
            .width('100%').height(48).padding({ left: 16, right: 16 }).alignItems(VerticalAlign.Center)
            .onClick(() => { this.handleLogout() })
          }
          .width('100%').margin({ top: 28, left: 16, right: 16, bottom: 8 })
          .alignItems(HorizontalAlign.Start)

          Blank(80)
        }.width('100%')
      }.scrollable(ScrollDirection.Vertical).scrollBar(BarState.Off).layoutWeight(1).width('100%')

      MiniPlayerBar({ onBarClick: () => { this.pathStack.pushPathByName('PlayerPage', '') }, onOpenPlaylist: () => { this.playlistDrawerVisible = true } })
    }.width('100%').height('100%')

    PlaylistDrawer({ visible: this.playlistDrawerVisible, onClose: () => { this.playlistDrawerVisible = false } })

    if (this.showNicknameDialog) {
      this.buildNicknameDialog()
    }
  }

  @Builder
  buildNicknameDialog() {
    Column() {
      Column() {
        Column() {
          Text('修改昵称').fontSize(17).fontWeight(FontWeight.Bold).fontColor('#FFFFFF').margin({ bottom: 20 })
          TextInput({ text: this.nicknameInput, placeholder: '请输入新昵称' })
            .fontSize(15).fontColor('#FFFFFF').placeholderColor('#666666')
            .backgroundColor('#2A2A2A').borderRadius(8)
            .height(44).padding({ left: 12, right: 12 })
            .onChange((value: string) => { this.nicknameInput = value })
          Row() {
            Button('取消')
              .fontSize(14).fontColor('#999999')
              .backgroundColor('rgba(255,255,255,0.08)')
              .layoutWeight(1).height(40).borderRadius(20)
              .onClick(() => { this.showNicknameDialog = false })
            Blank(16)
            Button('确定')
              .fontSize(14).fontColor('#121212')
              .backgroundColor('#D4AF37')
              .layoutWeight(1).height(40).borderRadius(20)
              .onClick(() => {
                this.nickname = this.nicknameInput.trim() || this.nickname
                this.showNicknameDialog = false
              })
          }.width('100%').margin({ top: 20 })
        }
        .padding({ left: 20, right: 20, top: 24, bottom: 20 })
      }
      .width('80%')
      .backgroundColor('#1E1E1E')
      .borderRadius(16)
    }
    .width('100%').height('100%')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .backgroundColor('rgba(0,0,0,0.7)')
    .onClick(() => { this.showNicknameDialog = false })
  }

  build() {
    Stack({ alignContent: Alignment.Top }) {
      Column() {
        if (this.loading) {
          Column() {
            Text('加载中...').fontSize(14).fontColor('#666666')
          }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
        } else {
          this.buildProfileContent()
        }
      }.width('100%').height('100%').backgroundColor('#121212')
    }.width('100%').height('100%')
  }
}

/**
 * FollowersPage — 我的粉丝
 *
 * 用户列表：头像 + 昵称 + 关注按钮（互关显示已关注）
 */
import { MiniPlayerBar } from '../components/MiniPlayerBar'
import { PlaylistDrawer } from '../components/PlaylistDrawer'
import { CachedImage } from '../components/CachedImage'
import { NetworkService, FollowUserData } from '../service/NetworkService'
import { promptAction } from '@kit.ArkUI'
import { hilog } from '@kit.PerformanceAnalysisKit'

const DOMAIN = 0x0017
const TAG = 'FollowersPage'

@Component
export struct FollowersPage {
  pathStack: NavPathStack = new NavPathStack()
  @State users: FollowUserData[] = []
  @State loading: boolean = true
  @State playlistDrawerVisible: boolean = false

  aboutToAppear(): void {
    this.loadData()
  }

  private async loadData(): Promise<void> {
    this.loading = true
    try {
      const resp = await NetworkService.getFollowers()
      if (resp && resp.code === 200 && resp.data) {
        this.users = resp.data
      }
    } catch (e) {
      hilog.warn(DOMAIN, TAG, 'loadData failed')
    } finally {
      this.loading = false
    }
  }

  private async toggleFollow(uid: number, idx: number): Promise<void> {
    const user = this.users[idx]
    if (!user) return
    try {
      if (user.isFollowing) {
        const resp = await NetworkService.unfollowUser(uid)
        if (resp && resp.code === 200) {
          const list = this.users.concat([])
          list[idx] = { userId: list[idx].userId, nickname: list[idx].nickname, avatarUrl: list[idx].avatarUrl, isFollowing: false, followedAt: list[idx].followedAt }
          this.users = list
        }
      } else {
        const resp = await NetworkService.followUser(uid)
        if (resp && resp.code === 200) {
          const list = this.users.concat([])
          list[idx] = { userId: list[idx].userId, nickname: list[idx].nickname, avatarUrl: list[idx].avatarUrl, isFollowing: true, followedAt: list[idx].followedAt }
          this.users = list
        }
      }
      const trigger = (AppStorage.get<number>('profileRefreshTrigger') ?? 0) + 1
      AppStorage.setOrCreate('profileRefreshTrigger', trigger)
    } catch (e) {
      promptAction.showToast({ message: '操作失败' })
    }
  }

  build() {
    Stack({ alignContent: Alignment.Top }) {
      Column() {
        if (this.loading) {
          Column() {
            Text('加载中...')
              .fontSize(14).fontColor('#666666')
          }
          .width('100%').layoutWeight(1)
          .justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
        } else {
          Scroll() {
            Column() {
              Blank(46)

              if (this.users.length === 0) {
                Column() {
                  Text('暂无粉丝')
                    .fontSize(15).fontColor('#666666')
                    .margin({ top: 80 })
                }
                .width('100%')
                .alignItems(HorizontalAlign.Center)
              }

              ForEach(this.users, (user: FollowUserData, idx: number) => {
                this.buildUserRow(user, idx)
              })

              Blank(68)
            }
            .width('100%')
          }
          .scrollable(ScrollDirection.Vertical)
          .scrollBar(BarState.Off)
          .layoutWeight(1)
          .width('100%')
        }

        MiniPlayerBar({
          onBarClick: () => { this.pathStack.pushPathByName('PlayerPage', '') },
          onOpenPlaylist: () => { this.playlistDrawerVisible = true }
        })
      }
      .width('100%')
      .height('100%')
      .backgroundColor('#121212')

      Row() {
        Image($rawfile('icon_arrow_left.svg'))
          .width(22).height(22).fillColor('#FFFFFF')
          .onClick(() => { this.pathStack.pop() })
        Blank()
        Row() {
          Column().width(2.5).height(2.5).borderRadius(1.25).backgroundColor('#FFFFFF')
          Column().width(2.5).height(2.5).borderRadius(1.25).backgroundColor('#FFFFFF').margin({ left: 4 })
          Column().width(2.5).height(2.5).borderRadius(1.25).backgroundColor('#FFFFFF').margin({ left: 4 })
        }
      }
      .width('100%')
      .height(46)
      .padding({ left: 16, right: 16, top: 10 })
      .alignItems(VerticalAlign.Center)
      .backgroundColor('#121212')

      PlaylistDrawer({
        visible: this.playlistDrawerVisible,
        onClose: () => { this.playlistDrawerVisible = false }
      })
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#121212')
  }

  @Builder
  buildUserRow(user: FollowUserData, idx: number) {
    Row() {
      if (user.avatarUrl && user.avatarUrl.length > 0) {
        CachedImage({
          url: user.avatarUrl,
          imgWidth: 48,
          imgHeight: 48,
          imgRadius: 24,
          fallbackColor: '#D4885A'
        })
      } else {
        Column() {
          Image($rawfile('icon_avatar.svg'))
            .width(24).height(24).fillColor('#FFFFFF')
        }
        .width(48).height(48)
        .borderRadius(24)
        .backgroundColor('#D4885A')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      }

      Text(user.nickname || '用户' + user.userId.toString())
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor('#FFFFFF')
        .layoutWeight(1)
        .margin({ left: 12 })

      Row() {
        Text(user.isFollowing ? '已关注' : '+ 关注')
          .fontSize(12)
          .fontColor(user.isFollowing ? 'rgba(255,255,255,0.6)' : '#D4AF37')
      }
      .height(30)
      .padding({ left: 14, right: 14 })
      .borderRadius(15)
      .backgroundColor(user.isFollowing ? 'rgba(255,255,255,0.08)' : 'rgba(212,175,55,0.12)')
      .alignItems(VerticalAlign.Center)
      .onClick(() => { this.toggleFollow(user.userId, idx) })
    }
    .width('100%')
    .height(64)
    .padding({ left: 20, right: 20 })
    .alignItems(VerticalAlign.Center)
  }
}

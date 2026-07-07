/**
 * ProfileTab — 我的页面 Tab
 *
 * 沉浸式透明导航 + 暖棕渐变头像区 + 内容标签 + 歌单列表
 */
import { TabNavBar } from './TabNavBar'
import { UserProfileHeader } from './UserProfileHeader'
import { PlaylistItem } from './PlaylistItem'
import { UserProfileData, FunctionButtonData, PlaylistEntryData } from '../common/HomeData'
import { promptAction } from '@kit.ArkUI'

@Component
export struct ProfileTab {
  @Prop topPadding: number = 10
  @Prop profileData: UserProfileData = { avatarColor: '#D4885A', avatarUrl: '', nickname: '', vipBadge: '', badgeCount: 0, following: 0, followers: 0, level: 0, listenHours: 0 }
  @Prop profileButtons: FunctionButtonData[] = []
  @Prop playlists: PlaylistEntryData[] = []
  @Prop contentTabIndex: number = 0
  @Prop categoryIndex: number = 0
  @Prop playlistCategories: string[] = []
  onOpenDrawer: () => void = () => {}
  onContentTabChange: (index: number) => void = () => {}
  onCategoryChange: (index: number) => void = () => {}
  onButtonClick: (index: number) => void = () => {}

  build() {
    Stack({ alignContent: Alignment.Top }) {
      Column() {
        Scroll() {
          Column() {
            UserProfileHeader({
              profile: this.profileData,
              buttons: this.profileButtons,
              onButtonClick: (index: number) => this.onButtonClick(index)
            })
            this.buildContentTabs()
            if (this.contentTabIndex === 0) {
              this.buildPlaylistSection()
            } else if (this.contentTabIndex === 1) {
              this.buildPlaceholder('播客', '播客节目即将上线')
            } else {
              this.buildPlaceholder('笔记', '音乐笔记即将上线')
            }
            Blank(40)
          }
        }
        .scrollable(ScrollDirection.Vertical)
        .scrollBar(BarState.Off)
        .width('100%')
        .layoutWeight(1)
      }
      .width('100%').height('100%')
      .backgroundColor('#121212')

      TabNavBar({
        title: '+ 添加状态',
        transparent: true,
        hasBadge: true,
        topPadding: this.topPadding,
        onMenuClick: () => this.onOpenDrawer()
      })
      .hitTestBehavior(HitTestMode.Transparent)
    }
    .width('100%')
    .layoutWeight(1)
  }

  @Builder
  buildContentTabs() {
    Row() {
      Text('音乐')
        .fontSize(16)
        .fontWeight(this.contentTabIndex === 0 ? FontWeight.Bold : FontWeight.Normal)
        .fontColor(this.contentTabIndex === 0 ? '#FFFFFF' : '#999999')
        .textAlign(TextAlign.Center)
        .layoutWeight(1)
        .padding({ top: 14, bottom: 12 })
        .onClick(() => this.onContentTabChange(0))

      Text('播客')
        .fontSize(16)
        .fontWeight(this.contentTabIndex === 1 ? FontWeight.Bold : FontWeight.Normal)
        .fontColor(this.contentTabIndex === 1 ? '#FFFFFF' : '#999999')
        .textAlign(TextAlign.Center)
        .layoutWeight(1)
        .padding({ top: 14, bottom: 12 })
        .onClick(() => this.onContentTabChange(1))

      Text('笔记')
        .fontSize(16)
        .fontWeight(this.contentTabIndex === 2 ? FontWeight.Bold : FontWeight.Normal)
        .fontColor(this.contentTabIndex === 2 ? '#FFFFFF' : '#999999')
        .textAlign(TextAlign.Center)
        .layoutWeight(1)
        .padding({ top: 14, bottom: 12 })
        .onClick(() => this.onContentTabChange(2))
    }
    .width('100%')
    .padding({ bottom: 4 })
  }

  @Builder
  buildPlaylistSection() {
    Column() {
      Row() {
        Row() {
          Row() {
            Column()
              .width(7).height(5)
              .border({ width: 1, color: '#B3B3B3' })
              .borderRadius({ topLeft: 2, topRight: 2 })
              .position({ x: 0, y: 3 })
            Column()
              .width(5).height(7)
              .border({ width: 1, color: '#B3B3B3' })
              .borderRadius(2)
          }
          .width(10).height(12)
          Text('近期')
            .fontSize(12).fontColor('#FFFFFF')
            .margin({ left: 4 })
        }
        .margin({ right: 16 })
        .onClick(() => this.onCategoryChange(0))

        Text('创建⁸')
          .fontSize(12)
          .fontColor(this.categoryIndex === 1 ? '#FFFFFF' : '#B3B3B3')
          .margin({ right: 16 })
          .onClick(() => this.onCategoryChange(1))

        Text('收藏²⁰')
          .fontSize(12)
          .fontColor(this.categoryIndex === 2 ? '#FFFFFF' : '#B3B3B3')
          .onClick(() => this.onCategoryChange(2))

        Blank()

        Image($rawfile('icon_search.svg'))
          .width(12).height(12).fillColor('#999999')
          .margin({ right: 16 })

        Row() {
          Column().width(3).height(3).borderRadius(1.5).backgroundColor('#999999')
          Column().width(3).height(3).borderRadius(1.5).backgroundColor('#999999').margin({ left: 4 })
          Column().width(3).height(3).borderRadius(1.5).backgroundColor('#999999').margin({ left: 4 })
        }
      }
      .width('100%')
      .padding({ left: 20, right: 20 })
      .height(40)
      .alignItems(VerticalAlign.Center)
      .margin({ top: 4, bottom: 4 })

      Column() {
        ForEach(this.playlists, (item: PlaylistEntryData, index: number) => {
          PlaylistItem({
            name: item.name,
            songCount: item.songCount,
            playCount: item.playCount,
            creatorName: item.creatorName,
            coverColor: item.coverColor,
            isFavorite: item.isFavorite,
            onItemClick: () => {
              promptAction.showToast({ message: item.name + '（即将上线）' })
            },
            onMoreClick: () => {
              promptAction.showToast({ message: item.isFavorite ? '心动模式（即将上线）' : '菜单（即将上线）' })
            }
          })
          if (index < this.playlists.length - 1) {
            Divider().color('#333333').strokeWidth(0.5).margin({ left: 80, right: 20 })
          }
        })
      }
    }
  }

  @Builder
  buildPlaceholder(title: string, subtitle: string) {
    Column() {
      Blank(60)
      Image($rawfile('icon_music.svg'))
        .width(40).height(40).fillColor('#555555')
        .margin({ bottom: 12 })
      Text(title)
        .fontSize(15).fontWeight(FontWeight.Medium).fontColor('#999999')
        .margin({ bottom: 4 })
      Text(subtitle)
        .fontSize(12).fontColor('#666666')
      Blank(60)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Center)
  }
}

/**
 * ProfileTab — 我的页面 Tab
 *
 * 沉浸式透明导航 + 暖棕渐变头像区 + 内容标签 + 歌单列表
 */
import { TabNavBar } from './TabNavBar'
import { UserProfileHeader } from './UserProfileHeader'
import { PlaylistItem } from './PlaylistItem'
import { CachedImage } from './CachedImage'
import { UserProfileData, FunctionButtonData, PlaylistEntryData } from '../common/HomeData'
import { NetworkService, PlaylistItemData } from '../service/NetworkService'
import { AppConfig } from '../common/AppConfig'
import { promptAction } from '@kit.ArkUI'
import { hilog } from '@kit.PerformanceAnalysisKit'

const DOMAIN = 0x000E
const TAG = 'ProfileTab'

const COVER_COLORS: string[] = [
  '#EC4141', '#4A90D9', '#E67E22', '#7B68EE', '#2ECC71',
  '#E74C3C', '#3498DB', '#9B59B6', '#1ABC9C', '#F39C12'
]

@Component
export struct ProfileTab {
  @Prop topPadding: number = 10
  @Prop profileData: UserProfileData = { avatarColor: '#D4885A', avatarUrl: '', nickname: '', vipBadge: '', badgeCount: 0, following: 0, followers: 0, level: 0, listenHours: 0 }
  @Prop profileButtons: FunctionButtonData[] = []
  @Prop contentTabIndex: number = 0
  @Prop categoryIndex: number = 1
  @Prop playlistViewMode: number = 0
  @StorageLink('favoriteCount') favoriteCount: number = 0
  @Prop @Watch('onCreateDialogTrigger') createDialogTrigger: number = 0
  @StorageProp('refreshFavoritesTrigger') @Watch('onRefreshFavorites') refreshFavoritesTrigger: number = 0
  @State favoriteCoverUrl: string = ''
  @StorageLink('favoritePlayCount') favoritePlayCount: number = 0
  @State myPlaylists: PlaylistEntryData[] = []
  @State favoritePlaylists: PlaylistEntryData[] = []
  @State defaultPlaylistId: number = 0
  @State loadingMy: boolean = false
  @State loadingFav: boolean = false
  @State showCreateDialog: boolean = false
  @State newPlaylistName: string = ''
  @State creatingPlaylist: boolean = false
  onOpenDrawer: () => void = () => {}
  onOpenManageDrawer: () => void = () => {}
  onContentTabChange: (index: number) => void = () => {}
  onCategoryChange: (index: number) => void = () => {}
  onButtonClick: (index: number) => void = () => {}
  onNavigateToPlaylist: (id: number) => void = () => {}
  onNavigateLocal: () => void = () => {}
  onNavigateFollowing: () => void = () => {}
  onNavigateFollowers: () => void = () => {}
  onNavigateLevel: () => void = () => {}

  aboutToAppear(): void {
    AppStorage.setOrCreate('favoriteCount', 0)
    AppStorage.setOrCreate('favoritePlayCount', 0)
    AppStorage.setOrCreate('refreshFavoritesTrigger', 0)
    this.loadFavoriteInfo()
    this.loadMyPlaylists()
    this.loadFavoritePlaylists()
  }

  onCreateDialogTrigger(): void {
    if (this.createDialogTrigger > 0) {
      this.showCreateDialog = true
    }
  }

  onRefreshFavorites(): void {
    if (this.refreshFavoritesTrigger > 0) {
      this.loadFavoritePlaylists()
    }
  }

  private async loadFavoriteInfo(): Promise<void> {
    try {
      const resp = await NetworkService.getFavorites(1, 1)
      if (resp && resp.code === 200 && resp.data) {
        AppStorage.setOrCreate('favoriteCount', Number(resp.data.total) || 0)
        if (resp.data.records && resp.data.records.length > 0) {
          const lastFav = resp.data.records[0]
          this.favoriteCoverUrl = lastFav.coverUrl || `${AppConfig.apiBaseUrl}/api/songs/${lastFav.id}/cover`
        }
      }
    } catch (e) {
      hilog.warn(DOMAIN, TAG, 'loadFavoriteInfo failed: %{public}s', (e as Error).message)
    }
  }

  private async loadMyPlaylists(): Promise<void> {
    this.loadingMy = true
    try {
      const resp = await NetworkService.getMyPlaylists()
      if (resp && resp.code === 200 && resp.data) {
        for (let i = 0; i < resp.data.length; i++) {
          const item = resp.data[i]
          if (item.type === 0) {
            this.defaultPlaylistId = item.id
            break
          }
        }
        const list: PlaylistEntryData[] = resp.data
          .map((item: PlaylistItemData, index: number): PlaylistEntryData => {
          return {
            id: item.id,
            name: item.name,
            coverUrl: item.coverUrl || '',
            coverColor: COVER_COLORS[index % COVER_COLORS.length],
            songCount: item.songCount || 0,
            type: item.type
          }
        })
        this.myPlaylists = list
      }
    } catch (e) {
      hilog.warn(DOMAIN, TAG, 'loadMyPlaylists failed: %{public}s', (e as Error).message)
    } finally {
      this.loadingMy = false
    }
  }

  private async loadFavoritePlaylists(): Promise<void> {
    this.loadingFav = true
    try {
      const resp = await NetworkService.getFavoritePlaylists()
      if (resp && resp.code === 200 && resp.data) {
        const list: PlaylistEntryData[] = resp.data.map((item: PlaylistItemData, index: number): PlaylistEntryData => {
          return {
            id: item.id,
            name: item.name,
            coverUrl: item.coverUrl || '',
            coverColor: COVER_COLORS[(index + 3) % COVER_COLORS.length],
            songCount: item.songCount || 0,
            type: item.type
          }
        })
        this.favoritePlaylists = list
      }
    } catch (e) {
      hilog.warn(DOMAIN, TAG, 'loadFavoritePlaylists failed: %{public}s', (e as Error).message)
    } finally {
      this.loadingFav = false
    }
  }

  async createNewPlaylist(): Promise<void> {
    const name = this.newPlaylistName.trim()
    if (name.length === 0) {
      promptAction.showToast({ message: '请输入歌单名称' })
      return
    }
    this.creatingPlaylist = true
    try {
      const resp = await NetworkService.createPlaylist(name)
      if (resp && resp.code === 200) {
        promptAction.showToast({ message: '创建成功' })
        this.showCreateDialog = false
        this.newPlaylistName = ''
        await this.loadMyPlaylists()
      } else {
        promptAction.showToast({ message: resp?.message || '创建失败' })
      }
    } catch (e) {
      hilog.warn(DOMAIN, TAG, 'createPlaylist failed: %{public}s', (e as Error).message)
      promptAction.showToast({ message: '创建失败，请稍后重试' })
    } finally {
      this.creatingPlaylist = false
    }
  }

  build() {
    Stack({ alignContent: Alignment.Top }) {
      Column() {
        Scroll() {
          Column() {
            UserProfileHeader({
              profile: this.profileData,
              buttons: this.profileButtons,
              onButtonClick: (index: number) => this.onButtonClick(index),
              onNavigateFollowing: () => this.onNavigateFollowing(),
              onNavigateFollowers: () => this.onNavigateFollowers(),
              onNavigateLevel: () => this.onNavigateLevel()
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
          .width('100%')
          .backgroundColor('#121212')
        }
        .scrollable(ScrollDirection.Vertical)
        .scrollBar(BarState.Off)
        .width('100%')
        .layoutWeight(1)
      }
      .width('100%').height('100%')
      .backgroundColor(Color.Transparent)

      TabNavBar({
        title: '+ 添加状态',
        transparent: true,
        hasBadge: true,
        topPadding: this.topPadding,
        onMenuClick: () => this.onOpenDrawer()
      })
      .hitTestBehavior(HitTestMode.Transparent)

      if (this.showCreateDialog) {
        this.buildCreateDialog()
      }
    }
    .width('100%')
    .layoutWeight(1)
    .linearGradient({
      angle: 180,
      colors: [
        ['#B87A50', 0.0],
        ['#2A1A1A', 0.3],
        ['#121212', 0.5]
      ]
    })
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
        .onClick(() => {
          this.onCategoryChange(1)
        })

        Text(this.myPlaylists.length > 0 ? `创建${this.myPlaylists.length}` : '创建')
          .fontSize(12)
          .fontColor(this.categoryIndex === 1 ? '#FFFFFF' : '#B3B3B3')
          .margin({ right: 16 })
          .onClick(() => {
            this.onCategoryChange(1)
          })

        Text(this.favoritePlaylists.length > 0 ? `收藏${this.favoritePlaylists.length}` : '收藏')
          .fontSize(12)
          .fontColor(this.categoryIndex === 2 ? '#FFFFFF' : '#B3B3B3')
          .onClick(() => {
            this.onCategoryChange(2)
          })

        Blank()

        Image($rawfile('icon_search.svg'))
          .width(12).height(12).fillColor('#999999')
          .margin({ right: 16 })

        Row() {
          Column().width(3).height(3).borderRadius(1.5).backgroundColor('#999999')
          Column().width(3).height(3).borderRadius(1.5).backgroundColor('#999999').margin({ left: 4 })
          Column().width(3).height(3).borderRadius(1.5).backgroundColor('#999999').margin({ left: 4 })
        }
        .onClick(() => this.onOpenManageDrawer())
      }
      .width('100%')
      .padding({ left: 20, right: 20 })
      .height(40)
      .alignItems(VerticalAlign.Center)
      .margin({ top: 4, bottom: 4 })

      Column() {
        if (this.categoryIndex === 1) {
          if (this.playlistViewMode === 0) {
            if (this.myPlaylists.length === 0 && !this.loadingMy) {
              Text('暂无自建歌单')
                .fontSize(13).fontColor('#666666')
                .margin({ top: 20 })
            }
            ForEach(this.myPlaylists, (item: PlaylistEntryData, index: number) => {
              PlaylistItem({
                name: item.name,
                songCount: item.songCount,
                coverColor: item.coverColor,
                coverUrl: item.coverUrl,
                onItemClick: () => {
                  this.onNavigateToPlaylist(item.id)
                },
                onMoreClick: () => {
                  promptAction.showToast({ message: '菜单（即将上线）' })
                }
              })
              if (index < this.myPlaylists.length - 1) {
                Divider().color('#333333').strokeWidth(0.5).margin({ left: 80, right: 20 })
              }
            })
          } else {
            this.buildGridSection(this.myPlaylists)
          }
        } else if (this.categoryIndex === 2) {
          if (this.playlistViewMode === 0) {
            if (this.favoritePlaylists.length === 0 && !this.loadingFav) {
              Text('暂无收藏歌单')
                .fontSize(13).fontColor('#666666')
                .margin({ top: 20 })
            }
            ForEach(this.favoritePlaylists, (item: PlaylistEntryData, index: number) => {
              PlaylistItem({
                name: item.name,
                songCount: item.songCount,
                coverColor: item.coverColor,
                coverUrl: item.coverUrl,
                onItemClick: () => {
                  this.onNavigateToPlaylist(item.id)
                },
                onMoreClick: () => {
                  promptAction.showToast({ message: '菜单（即将上线）' })
                }
              })
              if (index < this.favoritePlaylists.length - 1) {
                Divider().color('#333333').strokeWidth(0.5).margin({ left: 80, right: 20 })
              }
            })
          } else {
            this.buildGridSection(this.favoritePlaylists)
          }
        }
      }
    }
  }

  @Builder
  buildGridSection(items: PlaylistEntryData[]) {
    Column() {
      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(items, (item: PlaylistEntryData) => {
          this.buildGridCard(item)
        })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8 })
    }
    .width('100%')
  }

  @Builder
  buildGridCard(item: PlaylistEntryData) {
    Column() {
      if (item.coverUrl.length > 0) {
        CachedImage({
          url: item.coverUrl,
          imgWidth: 100,
          imgHeight: 100,
          imgRadius: 10,
          fallbackColor: item.coverColor
        })
      } else {
        Column() {
          Image($rawfile('icon_music.svg'))
            .width(40)
            .height(40)
            .fillColor('#FFFFFF')
        }
        .width(100)
        .height(100)
        .borderRadius(10)
        .backgroundColor(item.coverColor)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      }

      Text(item.name)
        .fontSize(12)
        .fontColor('#FFFFFF')
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .textAlign(TextAlign.Center)
        .width(100)
        .margin({ top: 6 })

      Text(`${item.songCount}首`)
        .fontSize(10)
        .fontColor('#999999')
        .margin({ top: 2 })
    }
    .width('33.33%')
    .alignItems(HorizontalAlign.Center)
    .padding({ bottom: 16 })
    .onClick(() => {
      if (item.id > 0) {
        this.onNavigateToPlaylist(item.id)
      }
    })
  }

  @Builder
  buildCreateDialog() {
    Column() {
      Column() {
        Text('新建歌单')
          .fontSize(17)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
          .margin({ bottom: 20 })

        TextInput({ text: this.newPlaylistName, placeholder: '请输入歌单名称' })
          .width('100%')
          .height(44)
          .fontSize(14)
          .fontColor('#FFFFFF')
          .placeholderColor('#666666')
          .backgroundColor('#1E1E1E')
          .borderRadius(8)
          .padding({ left: 12, right: 12 })
          .margin({ bottom: 20 })
          .onChange((value: string) => {
            this.newPlaylistName = value
          })

        Row() {
          Button('取消')
            .fontSize(14)
            .fontColor('#999999')
            .backgroundColor('rgba(255,255,255,0.08)')
            .borderRadius(20)
            .layoutWeight(1)
            .height(40)
            .onClick(() => {
              this.showCreateDialog = false
              this.newPlaylistName = ''
            })

          Button('创建')
            .fontSize(14)
            .fontColor('#121212')
            .backgroundColor('#D4AF37')
            .borderRadius(20)
            .layoutWeight(1)
            .height(40)
            .margin({ left: 12 })
            .enabled(!this.creatingPlaylist)
            .onClick(() => {
              this.createNewPlaylist()
            })
        }
        .width('100%')
      }
      .width('280vp')
      .backgroundColor('#1A1A1A')
      .borderRadius(16)
      .padding(20)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .backgroundColor('rgba(0,0,0,0.6)')
    .onClick(() => {
      this.showCreateDialog = false
      this.newPlaylistName = ''
    })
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

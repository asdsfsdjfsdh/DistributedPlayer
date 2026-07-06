/**
 * MainPage — 主页面框架
 *
 * Navigation + Tabs(4页) + 抽屉 + MiniPlayerBar + BottomTabBar
 * Tab 内容由 HomeTab / ProfileTab / DrawerPanel 组件承载
 */
import { MiniPlayerBar } from '../components/MiniPlayerBar'
import { BottomTabBar } from '../components/BottomTabBar'
import { PlayerViewModel } from '../viewmodel/PlayerViewModel'
import { FileScanService } from '../service/FileScanService'
import { DatabaseService } from '../service/DatabaseService'
import { Song } from '../model/Song'
import { promptAction } from '@kit.ArkUI'
import { hilog } from '@kit.PerformanceAnalysisKit'
import { http } from '@kit.NetworkKit'
import { fileIo } from '@kit.CoreFileKit'
import { PlayerPage } from '../pages/PlayerPage'
import { PlaylistPage } from '../pages/PlaylistPage'
import { HomeData, FeatureCardData, RecommendSongData } from '../common/HomeData'
import { UserProfileData, FunctionButtonData, PlaylistEntryData } from '../common/HomeData'
import { TabNavBar } from '../components/TabNavBar'
import { HomeTab } from '../components/HomeTab'
import { ProfileTab } from '../components/ProfileTab'
import { DrawerPanel } from '../components/DrawerPanel'

@Component
export struct MainPage {
  @Prop nickname: string = ''
  onLogout: () => void = () => {}

  @State currentTab: number = 0
  @State drawerOpen: boolean = false
  @State playerViewModel: PlayerViewModel = new PlayerViewModel()

  @State scannedSongs: Song[] = []
  @State scanLoading: boolean = false
  @State scanTip: string = ''

  @State featureCards: FeatureCardData[] = []
  private recommendSongs: RecommendSongData[] = []
  private recommendGroups: RecommendSongData[][] = []
  @State recommendPageIndex: number = 0
  private readonly recommendGroupHeight: number = 220

  @State profileData: UserProfileData = HomeData.getProfileData()
  private profileButtons: FunctionButtonData[] = HomeData.getFunctionButtons()
  @State playlists: PlaylistEntryData[] = []
  @State profileContentTab: number = 0
  @State playlistCategoryIndex: number = 0
  private playlistCategories: string[] = HomeData.getPlaylistCategories()

  private readonly topPadding: number = 10
  private tabsController: TabsController = new TabsController()
  private navPathStack: NavPathStack = new NavPathStack()

  aboutToAppear(): void {
    this.featureCards = HomeData.getFeatureCards()
    this.recommendSongs = HomeData.getRecommendSongs()
    this.recommendGroups = HomeData.chunkArray(this.recommendSongs, 3)
    this.playlists = HomeData.getPlaylistEntries()
  }

  build() {
    Navigation(this.navPathStack) {
      Stack() {
        Column() {
          Tabs({ controller: this.tabsController }) {
            TabContent() { this.buildHomeTab() }
            TabContent() { this.buildSearchTab() }
            TabContent() { this.buildNoteTab() }
            TabContent() { this.buildProfileTab() }
          }
          .layoutWeight(1)
          .barHeight(0)
          .scrollable(false)
          .onChange((index: number) => { this.currentTab = index })

          Divider().color('#333333').strokeWidth(0.5)

          MiniPlayerBar({
            onBarClick: () => { this.navPathStack.pushPathByName('PlayerPage', '') }
          })

          BottomTabBar({
            currentTab: this.currentTab,
            noteBadge: true,
            onTabChange: (index: number) => { this.tabsController.changeIndex(index) }
          })
        }
        .width('100%').height('100%')
        .backgroundColor('#121212')

        DrawerPanel({
          nickname: this.nickname,
          open: this.drawerOpen,
          onClose: () => { this.closeDrawer() }
        })
      }
      .width('100%').height('100%')
      .backgroundColor('#121212')
      .alignContent(Alignment.Start)
    }
    .navDestination(this.navDestinationBuilder)
    .hideTitleBar(true)
    .mode(NavigationMode.Stack)
  }

  @Builder
  navDestinationBuilder(name: string, param?: Object) {
    if (name === 'PlayerPage') {
      NavDestination() {
        PlayerPage({ pathStack: this.navPathStack })
      }
      .hideTitleBar(true)
    } else if (name === 'PlaylistPage') {
      NavDestination() {
        PlaylistPage({
          pathStack: this.navPathStack,
          playlistId: (param as Record<string, number>)?.playlistId ?? 0
        })
      }
      .hideTitleBar(true)
    }
  }

  // ==================== 抽屉控制 ====================

  private openDrawer(): void {
    animateTo({ duration: 280, curve: Curve.EaseOut }, () => { this.drawerOpen = true })
  }

  private closeDrawer(): void {
    animateTo({ duration: 280, curve: Curve.EaseOut }, () => { this.drawerOpen = false })
  }

  // ==================== Tab Builders ====================

  @Builder
  buildHomeTab() {
    HomeTab({
      topPadding: this.topPadding,
      featureCards: this.featureCards,
      recommendGroups: this.recommendGroups,
      recommendGroupHeight: this.recommendGroupHeight,
      recommendPageIndex: this.recommendPageIndex,
      onOpenDrawer: () => { this.openDrawer() },
      onPageChange: (index: number) => { this.recommendPageIndex = index },
      onNavigateToPlaylist: (playlistId: number) => {
        const param: Record<string, number> = { 'playlistId': playlistId }
        this.navPathStack.pushPathByName('PlaylistPage', param)
      }
    })
  }

  @Builder
  buildSearchTab() {
    Stack({ alignContent: Alignment.Top }) {
      Column() {
        Scroll() {
          Column() {
            Blank(Math.max(0, this.topPadding + 50))
            Image($rawfile('icon_search.svg')).width(48).height(48).fillColor('#999999').margin({ bottom: 12 })
            Text('搜索音乐').fontSize(18).fontWeight(FontWeight.Bold).fontColor('#FFFFFF').margin({ bottom: 6 })
            Text('搜索歌曲 / 歌手 / 歌单').fontSize(13).fontColor('#999999')
          }
          .width('100%').height('100%')
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
        }
        .scrollable(ScrollDirection.Vertical).scrollBar(BarState.Off)
        .layoutWeight(1).width('100%')
      }
      .width('100%').height('100%').backgroundColor('#121212')

      TabNavBar({
        title: '搜索',
        topPadding: this.topPadding,
        onMenuClick: () => { this.openDrawer() }
      })
    }
    .width('100%').layoutWeight(1)
  }

  @Builder
  buildNoteTab() {
    Stack({ alignContent: Alignment.Top }) {
      Column() {
        Scroll() {
          Column() {
            Blank(Math.max(0, this.topPadding + 50))
            Image($rawfile('icon_edit.svg')).width(48).height(48).fillColor('#999999').margin({ bottom: 12 })
            Text('音乐笔记').fontSize(18).fontWeight(FontWeight.Bold).fontColor('#FFFFFF').margin({ bottom: 6 })
            Text('记录你的音乐感悟').fontSize(13).fontColor('#999999')
          }
          .width('100%').height('100%')
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
        }
        .scrollable(ScrollDirection.Vertical).scrollBar(BarState.Off)
        .layoutWeight(1).width('100%')
      }
      .width('100%').height('100%').backgroundColor('#121212')

      TabNavBar({
        title: '笔记',
        topPadding: this.topPadding,
        onMenuClick: () => { this.openDrawer() }
      })
    }
    .width('100%').layoutWeight(1)
  }

  @Builder
  buildProfileTab() {
    ProfileTab({
      topPadding: this.topPadding,
      profileData: this.profileData,
      profileButtons: this.profileButtons,
      playlists: this.playlists,
      contentTabIndex: this.profileContentTab,
      categoryIndex: this.playlistCategoryIndex,
      playlistCategories: this.playlistCategories,
      onOpenDrawer: () => { this.openDrawer() },
      onContentTabChange: (index: number) => { this.profileContentTab = index },
      onCategoryChange: (index: number) => { this.playlistCategoryIndex = index },
      onButtonClick: (index: number) => {
        promptAction.showToast({ message: this.profileButtons[index].label + '（即将上线）' })
      }
    })
  }

  // ==================== 扫描方法 ====================

  private async doScan(): Promise<void> {
    this.scanLoading = true
    this.scanTip = '正在扫描...'
    try {
      const songs = await FileScanService.scan([getContext(this).filesDir])
      this.scannedSongs = songs
      if (songs.length > 0) {
        this.scanTip = `找到 ${songs.length} 首歌曲`
        this.playerViewModel.playPlaylist(songs, 0)
      } else {
        this.scanTip = '未找到本地音乐，正在获取测试音频...'
        await this.downloadTestAudio()
      }
    } catch (err) {
      this.scanTip = '扫描失败'
      promptAction.showToast({ message: '扫描失败，请检查权限' })
    } finally {
      this.scanLoading = false
    }
  }

  private async downloadTestAudio(): Promise<void> {
    const testUrl = 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-1.mp3'
    const localPath = `${getContext(this).filesDir}/test_audio.mp3`
    try {
      const httpRequest = http.createHttp()
      const response = await httpRequest.request(testUrl, {
        method: http.RequestMethod.GET,
        expectDataType: http.HttpDataType.ARRAY_BUFFER,
        connectTimeout: 30000,
        readTimeout: 30000
      })
      if (response.responseCode !== 200) {
        httpRequest.destroy()
        throw new Error(`HTTP ${response.responseCode}`)
      }
      const buffer = response.result as ArrayBuffer
      httpRequest.destroy()
      const file = fileIo.openSync(localPath, fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC)
      fileIo.writeSync(file.fd, buffer)
      fileIo.closeSync(file)
      const song = Song.create({
        id: localPath, title: '测试音频', artist: 'SoundHelix', album: '默认专辑',
        duration: 0, filePath: localPath, coverUrl: '', source: 0, scanTime: Date.now()
      })
      await DatabaseService.insertSong(song)
      this.scannedSongs = [song]
      this.scanTip = '已获取测试音频，点击播放'
      await this.playerViewModel.playSong(song)
    } catch (err) {
      this.scanTip = '获取测试音频失败'
      hilog.warn(0x0000, 'MainPage', 'Download test audio failed: %{public}s', (err as Error).message)
      promptAction.showToast({ message: '获取测试音频失败，请检查网络' })
    }
  }
}

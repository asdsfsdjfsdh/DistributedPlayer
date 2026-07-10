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
import { FavoritesPage } from '../pages/FavoritesPage'
import { HistoryPage } from '../pages/HistoryPage'
import { HomeData, FeatureCardData, RecommendSongData } from '../common/HomeData'
import { UserProfileData, FunctionButtonData } from '../common/HomeData'
import { TabNavBar } from '../components/TabNavBar'
import { HomeTab } from '../components/HomeTab'
import { ProfileTab } from '../components/ProfileTab'
import { SearchTab } from '../components/SearchTab'
import { SearchPage } from '../pages/SearchPage'
import { LevelPage } from '../pages/LevelPage'
import { FollowingPage } from '../pages/FollowingPage'
import { FollowersPage } from '../pages/FollowersPage'
import { UserProfilePage } from '../pages/UserProfilePage'
import { CommentPage } from '../pages/CommentPage'
import { DrawerPanel } from '../components/DrawerPanel'
import { PlaylistDrawer } from '../components/PlaylistDrawer'
import { PlaylistManageDrawer } from '../components/PlaylistManageDrawer'
import { LocalMusicPage } from '../pages/LocalMusicPage'
import { NetworkService, RecommendSongApiData, UserProfileApiData, HistoryRecordData } from '../service/NetworkService'
import { AppConfig } from '../common/AppConfig'
import { AudioService } from '../service/AudioService'
import { DownloadService } from '../service/DownloadService'

const DOMAIN = 0x0004

@Component
export struct MainPage {
  @Prop nickname: string = ''
  onLogout: () => void = () => {}

  @State currentTab: number = 0
  @State drawerOpen: boolean = false
  @State playlistDrawerVisible: boolean = false
  @State manageDrawerVisible: boolean = false
  @State playlistViewMode: number = 0
  @State playlistDefaultCategory: number = 1
  @State createDialogTrigger: number = 0
  @State favoriteSongBackendIds: number[] = []
  @State playerViewModel: PlayerViewModel = new PlayerViewModel()

  @State scannedSongs: Song[] = []
  @State scanLoading: boolean = false
  @State scanTip: string = ''

  @State featureCards: FeatureCardData[] = []
  @State recommendSongs: RecommendSongData[] = []
  @State recommendGroups: RecommendSongData[][] = []
  @State recommendPageIndex: number = 0
  @State recommendLoading: boolean = true
  private readonly recommendGroupHeight: number = 220

  @State profileData: UserProfileData = HomeData.getProfileData()
  @StorageLink('profileRefreshTrigger') @Watch('onProfileRefresh') profileRefreshTrigger: number = 0
  private profileButtons: FunctionButtonData[] = HomeData.getFunctionButtons()
  @State profileContentTab: number = 0
  @State playlistCategoryIndex: number = 1

  private readonly topPadding: number = 10
  private tabsController: TabsController = new TabsController()
  private navPathStack: NavPathStack = new NavPathStack()

  aboutToAppear(): void {
    AppStorage.setOrCreate('profileRefreshTrigger', 0)
    DownloadService.init(getContext(this))
    this.featureCards = HomeData.getFeatureCards()
    this.loadRecommendSongs()
    this.loadFeatureCardCovers()
    this.loadProfile()
  }

  onProfileRefresh(): void {
    this.loadProfile()
  }

  private async loadProfile(): Promise<void> {
    try {
      const resp = await NetworkService.getMyProfile()
      if (resp && resp.code === 200 && resp.data) {
        const d = resp.data
        this.profileData = {
          avatarColor: '#D4885A',
          avatarUrl: d.avatarUrl || '',
          nickname: d.nickname || '音乐爱好者',
          vipBadge: this.profileData.vipBadge,
          badgeCount: this.profileData.badgeCount,
          following: d.following ?? 0,
          followers: d.followers ?? 0,
          level: d.level ?? 1,
          listenHours: d.listenHours ?? 0,
          hoursToNextLevel: d.hoursToNextLevel ?? 0,
          playlistCount: d.playlistCount ?? 0
        }
      }
    } catch (e) {
      hilog.warn(DOMAIN, 'MainPage', 'loadProfile failed: %{public}s', (e as Error).message)
    }
  }

  private async loadFeatureCardCovers(): Promise<void> {
    for (const card of this.featureCards) {
      if (card.playlistId === undefined || card.playlistId < 1) continue
      try {
        const resp = await NetworkService.getPlaylistDetail(card.playlistId)
        if (resp && resp.code === 200 && resp.data && resp.data.coverUrl) {
          card.coverUrl = resp.data.coverUrl
        } else if (resp && resp.code === 200 && resp.data && resp.data.songs && resp.data.songs.length > 0) {
          card.coverUrl = resp.data.songs[0].coverUrl || ''
        }
      } catch (e) {
        hilog.warn(DOMAIN, 'MainPage', 'loadCardCover %{public}s failed', card.title)
      }
    }
    this.featureCards = this.featureCards.concat([])
  }

  private async loadRecommendSongs(): Promise<void> {
    this.recommendLoading = true
    try {
      const resp = await NetworkService.getRecommendedSongs(9)
      if (resp && resp.code === 200 && resp.data) {
        const recs: RecommendSongData[] = resp.data.map((s: RecommendSongApiData, index: number): RecommendSongData => {
          const colors = ['#4A90D9', '#E67E22', '#7B68EE', '#2ECC71', '#E74C3C', '#3498DB', '#9B59B6', '#1ABC9C', '#F39C12']
          const item: RecommendSongData = {
            id: `rec_${s.id}`,
            title: s.title,
            artist: s.artist || '未知',
            coverColor: colors[index % colors.length],
            backendId: s.id,
            coverUrl: s.coverUrl,
            duration: s.duration
          }
          return item
        })
        this.recommendSongs = recs
        this.recommendGroups = HomeData.chunkArray(recs, 3)
      }
    } catch (e) {
      hilog.warn(DOMAIN, 'MainPage', 'loadRecommend failed: %{public}s', (e as Error).message)
      // fallback to mock
      this.recommendSongs = HomeData.getRecommendSongs()
      this.recommendGroups = HomeData.chunkArray(this.recommendSongs, 3)
    } finally {
      this.recommendLoading = false
    }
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
          .onChange((index: number) => {
            this.currentTab = index
            if (index === 3) {
              this.loadProfile()
            }
          })

          Divider().color('#333333').strokeWidth(0.5)

          MiniPlayerBar({
            onBarClick: () => { this.navPathStack.pushPathByName('PlayerPage', '') },
            onOpenPlaylist: () => { this.playlistDrawerVisible = true }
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
          onClose: () => { this.closeDrawer() },
          onNavigateToFavorites: () => { this.navPathStack.pushPathByName('FavoritesPage', '') },
          onNavigateToHistory: () => { this.navPathStack.pushPathByName('HistoryPage', '') },
          onNavigateToProfile: () => { this.navPathStack.pushPathByName('UserProfilePage', '') },
          onLogout: () => { this.onLogout() }
        })

        PlaylistDrawer({
          visible: this.playlistDrawerVisible,
          onClose: () => { this.playlistDrawerVisible = false }
        })

        PlaylistManageDrawer({
          visible: this.manageDrawerVisible,
          viewMode: this.playlistViewMode,
          defaultCategory: this.playlistDefaultCategory,
          onClose: () => { this.manageDrawerVisible = false },
          onViewModeChange: (mode: number) => { this.playlistViewMode = mode },
          onCreatePlaylist: () => {
            this.createDialogTrigger++
          },
          onDefaultCategoryChange: (cat: number) => { this.playlistDefaultCategory = cat }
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
    } else if (name === 'FavoritesPage') {
      NavDestination() {
        FavoritesPage({ pathStack: this.navPathStack })
      }
      .hideTitleBar(true)
    } else if (name === 'HistoryPage') {
      NavDestination() {
        HistoryPage({ pathStack: this.navPathStack })
      }
      .hideTitleBar(true)
    } else if (name === 'SearchPage') {
      NavDestination() {
        SearchPage({ pathStack: this.navPathStack })
      }
      .hideTitleBar(true)
    } else if (name === 'LevelPage') {
      NavDestination() {
        LevelPage({ pathStack: this.navPathStack })
      }
      .hideTitleBar(true)
    } else if (name === 'FollowingPage') {
      NavDestination() {
        FollowingPage({ pathStack: this.navPathStack })
      }
      .hideTitleBar(true)
    } else if (name === 'FollowersPage') {
      NavDestination() {
        FollowersPage({ pathStack: this.navPathStack })
      }
      .hideTitleBar(true)
    } else if (name === 'UserProfilePage') {
      NavDestination() {
        UserProfilePage({ pathStack: this.navPathStack })
      }
      .hideTitleBar(true)
    } else if (name === 'CommentPage') {
      NavDestination() {
        CommentPage({
          pathStack: this.navPathStack,
          targetType: (param as Record<string, number>)?.targetType ?? 0,
          targetId: (param as Record<string, number>)?.targetId ?? 0
        })
      }
      .hideTitleBar(true)
    } else if (name === 'LocalMusicPage') {
      NavDestination() {
        LocalMusicPage({ pathStack: this.navPathStack })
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

  private async toggleFollowSong(backendId: number): Promise<void> {
    const idx = this.favoriteSongBackendIds.indexOf(backendId)
    try {
      if (idx >= 0) {
        await NetworkService.removeFavorite(backendId)
        const newIds = this.favoriteSongBackendIds.concat([])
        newIds.splice(idx, 1)
        this.favoriteSongBackendIds = newIds
        AppStorage.setOrCreate('favoriteCount', Math.max(0, (AppStorage.get<number>('favoriteCount') ?? 0) - 1))
        promptAction.showToast({ message: '已取消关注' })
      } else {
        await NetworkService.addFavorite(backendId)
        this.favoriteSongBackendIds = this.favoriteSongBackendIds.concat([backendId])
        AppStorage.setOrCreate('favoriteCount', (AppStorage.get<number>('favoriteCount') ?? 0) + 1)
        promptAction.showToast({ message: '已关注' })
      }
    } catch (e) {
      promptAction.showToast({ message: '操作失败，请稍后重试' })
    }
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
      favoriteBackendIds: this.favoriteSongBackendIds,
      onOpenDrawer: () => { this.openDrawer() },
      onPageChange: (index: number) => { this.recommendPageIndex = index },
      onNavigateToPlaylist: (playlistId: number) => {
        const param: Record<string, number> = { 'playlistId': playlistId }
        this.navPathStack.pushPathByName('PlaylistPage', param)
      },
      onPlaySong: (song: RecommendSongData) => {
        if (song.backendId === undefined) return
        const streamUrl = `${AppConfig.apiBaseUrl}/api/songs/${song.backendId}/stream.mp3`
        const coverUrl = song.coverUrl ?? `${AppConfig.apiBaseUrl}/api/songs/${song.backendId}/cover`
        const s = Song.create({
          id: `online_${song.backendId}`,
          title: song.title,
          artist: song.artist || '未知',
          duration: (song.duration || 0) * 1000,
          filePath: streamUrl,
          coverUrl: coverUrl,
          source: 1,
          scanTime: Date.now()
        })
        AudioService.playSong(s)
      },
      onFollowSong: (backendId: number) => {
        this.toggleFollowSong(backendId)
      },
      onPersonalRoaming: () => {
        this.startPersonalRoaming()
      }
    })
  }

  /** 私人漫游 — 播放用户最近听的十首歌 */
  private async startPersonalRoaming(): Promise<void> {
    try {
      const resp = await NetworkService.getHistory(1, 10)
      if (!resp || resp.code !== 200 || !resp.data || resp.data.records.length === 0) {
        promptAction.showToast({ message: '暂无播放记录，先听几首歌吧' })
        return
      }
      const songList: Song[] = resp.data.records.map((r: HistoryRecordData) => {
        const s = r.song
        const streamUrl = `${AppConfig.apiBaseUrl}/api/songs/${s.id}/stream.mp3`
        const coverUrl = s.coverUrl || `${AppConfig.apiBaseUrl}/api/songs/${s.id}/cover`
        return Song.create({
          id: `online_${s.id}`,
          title: s.title,
          artist: s.artist || '未知',
          album: s.album || '',
          duration: (s.duration || 0) * 1000,
          filePath: streamUrl,
          coverUrl: coverUrl,
          source: 1,
          scanTime: Date.now()
        })
      })
      AudioService.setPlaylist(songList, 0)
      this.navPathStack.pushPathByName('PlayerPage', '')
    } catch (e) {
      promptAction.showToast({ message: '加载失败，请稍后重试' })
    }
  }

  @Builder
  buildSearchTab() {
    SearchTab({
      topPadding: this.topPadding,
      onOpenDrawer: () => { this.openDrawer() },
      onNavigateToSearch: () => { this.navPathStack.pushPathByName('SearchPage', '') }
    })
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
      contentTabIndex: this.profileContentTab,
      categoryIndex: this.playlistCategoryIndex,
      playlistViewMode: this.playlistViewMode,
      createDialogTrigger: this.createDialogTrigger,
      onOpenDrawer: () => { this.openDrawer() },
      onOpenManageDrawer: () => { this.manageDrawerVisible = true },
      onContentTabChange: (index: number) => { this.profileContentTab = index },
      onCategoryChange: (index: number) => { this.playlistCategoryIndex = index },
      onButtonClick: (index: number) => {
        if (index === 0) {
          this.navPathStack.pushPathByName('HistoryPage', '')
          return
        }
        if (index === 1) {
          this.navPathStack.pushPathByName('LocalMusicPage', '')
          return
        }
        promptAction.showToast({ message: this.profileButtons[index].label + '（即将上线）' })
      },
      onNavigateToPlaylist: (id: number) => {
        const param: Record<string, number> = { 'playlistId': id }
        this.navPathStack.pushPathByName('PlaylistPage', param)
      },
      onNavigateLocal: () => { this.navPathStack.pushPathByName('LocalMusicPage', '') },
      onNavigateFollowing: () => { this.navPathStack.pushPathByName('FollowingPage', '') },
      onNavigateFollowers: () => { this.navPathStack.pushPathByName('FollowersPage', '') },
      onNavigateLevel: () => { this.navPathStack.pushPathByName('LevelPage', '') }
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
      hilog.warn(DOMAIN, 'MainPage', 'Download test audio failed: %{public}s', (err as Error).message)
      promptAction.showToast({ message: '获取测试音频失败，请检查网络' })
    }
  }
}

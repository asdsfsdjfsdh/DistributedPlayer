/**
 * MainPage — 主页面框架
 *
 * 布局结构：
 *   Navigation(NavPathStack)
 *   └── Column
 *       ├── Tabs（layoutWeight:1，隐藏默认TabBar）
 *       │   ├── 首页 tab
 *       │   ├── 搜索 tab
 *       │   ├── 笔记 tab
 *       │   └── 我的 tab
 *       ├── MiniPlayerBar（通过 @ObjectLink 共享 PlayerViewModel）
 *       └── BottomTabBar（56vp）
 *
 * Page 职责：页面布局 + Tab 导航，不持有播放状态/业务逻辑。
 */
import { MiniPlayerBar } from '../components/MiniPlayerBar'
import { BottomTabBar } from '../components/BottomTabBar'
import { PlayerViewModel } from '../viewmodel/PlayerViewModel'
import { hilog } from '@kit.PerformanceAnalysisKit'

const DOMAIN = 0x0007
const TAG = 'MainPage'

@Component
export struct MainPage {
  @Prop nickname: string = ''
  onLogout: () => void = () => {}

  @State currentTab: number = 0

  /** 播放栏视图模型，由 Page 持有，通过 @ObjectLink 传递给 MiniPlayerBar */
  @State playerViewModel: PlayerViewModel = new PlayerViewModel()

  /** Tab 切换控制器 */
  private tabsController: TabsController = new TabsController()
  /** NavPathStack 预留，子页面路由映射在 navDestinationBuilder 中定义 */
  private navPathStack: NavPathStack = new NavPathStack()

  aboutToAppear(): void {
    this.playerViewModel.checkLastPlayHistory()
  }

  build() {
    Navigation(this.navPathStack) {
      Column() {
        // Tab 内容区
        Tabs({ controller: this.tabsController }) {
          TabContent() {
            this.buildHomeTab()
          }

          TabContent() {
            this.buildSearchTab()
          }

          TabContent() {
            this.buildNoteTab()
          }

          TabContent() {
            this.buildProfileTab()
          }
        }
        .layoutWeight(1)
        .barHeight(0)
        .scrollable(false)
        .onChange((index: number) => {
          this.currentTab = index
        })

        // 内容与播放栏分割线
        Divider()
          .color('#333333')
          .strokeWidth(0.5)

        // MiniPlayerBar — 自包含组件，状态与逻辑在 PlayerViewModel 中
        MiniPlayerBar({ viewModel: this.playerViewModel })

        // BottomTabBar
        BottomTabBar({
          currentTab: this.currentTab,
          onTabChange: (index: number) => {
            this.tabsController.changeIndex(index)
          }
        })
      }
      .width('100%')
      .height('100%')
      .backgroundColor('#1A1A1A')
    }
    .navDestination(this.navDestinationBuilder)
    .hideTitleBar(true)
    .mode(NavigationMode.Stack)
  }

  /**
   * 子页面路由映射（空路由表，后续阶段填充）
   */
  @Builder
  navDestinationBuilder(name: string) {
    // TODO: 添加子页面路由
    // if (name === 'PlayerPage')   { PlayerPage() }
    // if (name === 'PlaylistPage') { PlaylistPage() }
    // if (name === 'SearchPage')   { SearchPage() }
  }

  // ==================== Tab 内容 Builder ====================

  /**
   * 首页 Tab — 音乐发现
   */
  @Builder
  buildHomeTab() {
    Column() {
      // 顶部标题栏
      Row() {
        Text('鸿蒙悦音')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')

        Blank()

        Image($rawfile('icon_search.svg'))
          .width(22)
          .height(22)
          .fillColor('#FFFFFF')
          .onClick(() => {
            this.currentTab = 1
          })
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 48, bottom: 12 })

      // 内容占位
      Column() {
        Image($rawfile('icon_music.svg'))
          .width(48)
          .height(48)
          .fillColor('#999999')
          .margin({ bottom: 12 })

        Text('发现音乐')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
          .margin({ bottom: 6 })

        Text('推荐歌单 / 新歌速递 / 热门榜单')
          .fontSize(13)
          .fontColor('#999999')
      }
      .width('100%')
      .layoutWeight(1)
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#1A1A1A')
  }

  /**
   * 搜索 Tab — 歌曲 / 歌手 / 歌单搜索
   */
  @Builder
  buildSearchTab() {
    Column() {
      Row() {
        Text('搜索')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 48, bottom: 12 })

      Column() {
        Image($rawfile('icon_search.svg'))
          .width(48)
          .height(48)
          .fillColor('#999999')
          .margin({ bottom: 12 })

        Text('搜索音乐')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
          .margin({ bottom: 6 })

        Text('搜索歌曲 / 歌手 / 歌单')
          .fontSize(13)
          .fontColor('#999999')
      }
      .width('100%')
      .layoutWeight(1)
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#1A1A1A')
  }

  /**
   * 笔记 Tab — 音乐感悟记录
   */
  @Builder
  buildNoteTab() {
    Column() {
      Row() {
        Text('笔记')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 48, bottom: 12 })

      Column() {
        Image($rawfile('icon_edit.svg'))
          .width(48)
          .height(48)
          .fillColor('#999999')
          .margin({ bottom: 12 })

        Text('音乐笔记')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
          .margin({ bottom: 6 })

        Text('记录你的音乐感悟')
          .fontSize(13)
          .fontColor('#999999')
      }
      .width('100%')
      .layoutWeight(1)
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#1A1A1A')
  }

  /**
   * 我的 Tab — 个人中心
   */
  @Builder
  buildProfileTab() {
    Column() {
      Row() {
        Text('我的')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')

        Blank()

        Text('退出')
          .fontSize(13)
          .fontColor('#999999')
          .onClick(() => {
            this.onLogout()
          })
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 48, bottom: 12 })

      Column() {
        // 头像占位
        Column() {
          if (this.nickname.length > 0) {
            Text(this.nickname.charAt(0).toUpperCase())
              .fontSize(28)
              .fontColor('#FFFFFF')
          } else {
            Image($rawfile('icon_avatar.svg'))
              .width(28)
              .height(28)
              .fillColor('#FFFFFF')
          }
        }
        .width(64)
        .height(64)
        .borderRadius(32)
        .backgroundColor('#333333')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .margin({ bottom: 12 })

        Text(this.nickname || '未登录')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
          .margin({ bottom: 6 })

        Text('个人中心 / 我的收藏 / 本地音乐')
          .fontSize(13)
          .fontColor('#999999')
      }
      .width('100%')
      .layoutWeight(1)
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#1A1A1A')
  }
}

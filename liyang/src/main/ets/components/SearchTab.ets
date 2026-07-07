/**
 * SearchTab — 搜索页 Tab
 *
 * 分类入口模块（深色 #111111）：
 *  - 顶部5项功能图标栏（排行榜 / 歌手 / 曲风 / 新歌新碟 / 听书），全宽均分
 *  - 双列分类卡片网格：封面图 + 底部半透明黑色渐变遮罩 + 左下角主/副标题
 *
 * 与 HomeTab 同级，由 MainPage 的「搜索」TabContent 承载。
 */
import { TabNavBar } from './TabNavBar'
import { CachedImage } from './CachedImage'
import { promptAction } from '@kit.ArkUI'

interface TopEntryData {
  label: string
  icon: Resource
}

interface CategoryCardData {
  title: string
  subtitle: string
  coverUrl: string
}

@Component
export struct SearchTab {
  @Prop topPadding: number = 10
  onOpenDrawer: () => void = () => {}

  private readonly entries: TopEntryData[] = [
    { label: '排行榜', icon: $rawfile('icon_ranking.svg') },
    { label: '歌手', icon: $rawfile('icon_singer.svg') },
    { label: '曲风', icon: $rawfile('icon_genre.svg') },
    { label: '新歌新碟', icon: $rawfile('icon_newrelease.svg') },
    { label: '听书', icon: $rawfile('icon_audiobook.svg') }
  ]

  private readonly cards: CategoryCardData[] = [
    { title: '官方电音榜', subtitle: '每周更新 · 50首', coverUrl: 'https://picsum.photos/seed/c1/360/220' },
    { title: '华语流行', subtitle: '潮流华语精选', coverUrl: 'https://picsum.photos/seed/c2/360/220' },
    { title: '欧美热门', subtitle: 'Billboard 排行', coverUrl: 'https://picsum.photos/seed/c3/360/220' },
    { title: '电子音浪', subtitle: 'EDM 舞曲大赏', coverUrl: 'https://picsum.photos/seed/c4/360/220' },
    { title: '新歌速递', subtitle: '本周新碟首发', coverUrl: 'https://picsum.photos/seed/c5/360/220' },
    { title: '日韩风向', subtitle: 'J-POP / K-POP', coverUrl: 'https://picsum.photos/seed/c6/360/220' },
    { title: '民谣现场', subtitle: '不插电精选', coverUrl: 'https://picsum.photos/seed/c7/360/220' },
    { title: '有声书馆', subtitle: '听书 · 相声 · 广播剧', coverUrl: 'https://picsum.photos/seed/c8/360/220' }
  ]

  build() {
    Stack({ alignContent: Alignment.Top }) {
      Column() {
        Scroll() {
          Column() {
            Blank(this.topPadding + 44)
            this.buildTopIconBar()
            this.buildCategoryGrid()
            Blank(40)
          }
          .width('100%')
        }
        .scrollable(ScrollDirection.Vertical)
        .scrollBar(BarState.Off)
        .layoutWeight(1)
        .width('100%')
      }
      .width('100%')
      .height('100%')
      .backgroundColor('#111111')

      TabNavBar({
        title: '搜索',
        topPadding: this.topPadding,
        onMenuClick: () => this.onOpenDrawer()
      })
    }
    .width('100%')
    .layoutWeight(1)
  }

  // ==================== 顶部5项功能图标栏 ====================

  @Builder
  buildTopIconBar() {
    Row() {
      ForEach(this.entries, (entry: TopEntryData) => {
        Column() {
          Image(entry.icon)
            .width(48)
            .height(48)
          Text(entry.label)
            .fontSize(13)
            .fontColor('#FFFFFF')
            .margin({ top: 8 })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Center)
        .onClick(() => this.onEntryClick(entry.label))
      })
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 6, bottom: 6 })
    .margin({ bottom: 20 })
  }

  // ==================== 双列分类卡片网格 ====================

  @Builder
  buildCategoryGrid() {
    Grid() {
      ForEach(this.cards, (card: CategoryCardData) => {
        GridItem() {
          this.buildCategoryCard(card)
        }
      })
    }
    .columnsTemplate('1fr 1fr')
    .columnsGap(12)
    .rowsGap(12)
    .padding({ left: 16, right: 16 })
    .width('100%')
  }

  @Builder
  buildCategoryCard(card: CategoryCardData) {
    Stack({ alignContent: Alignment.BottomStart }) {
      CachedImage({
        url: card.coverUrl,
        imgWidth: '100%',
        imgHeight: '100%',
        imgRadius: 12,
        fallbackColor: '#2A2A2A'
      })

      // 底部「从下往上」的半透明黑色渐变遮罩（透明 0 → 60% #00000099）
      Column()
        .width('100%')
        .aspectRatio(1.6)
        .linearGradient({
          angle: 0,
          colors: [['#00000099', 0.0], ['#00000000', 1.0]]
        })

      // 左下角主/副标题
      Column() {
        Text(card.title)
          .fontSize(19)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(card.subtitle)
          .fontSize(13)
          .fontColor('#FFFFFF')
          .opacity(0.8)
          .margin({ top: 4 })
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .padding({ left: 16, bottom: 28 })
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .aspectRatio(1.6)
    .borderRadius(12)
    .clip(true)
    .onClick(() => this.onCardClick(card.title))
  }

  // ==================== 交互 ====================

  private onEntryClick(label: string): void {
    try {
      promptAction.showToast({ message: label + '（即将上线）' })
    } catch (error) {
      // TODO: Implement error handling.
    }
  }

  private onCardClick(title: string): void {
    try {
      promptAction.showToast({ message: '进入分类: ' + title })
    } catch (error) {
      // TODO: Implement error handling.
    }
  }
}
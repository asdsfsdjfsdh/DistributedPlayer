/**
 * HomeTab — 首页音乐发现 Tab
 *
 * 固定导航栏 + 横向功能卡片 + Swiper 推荐区
 */
import { TabNavBar } from './TabNavBar'
import { FeatureCard } from './FeatureCard'
import { RecommendSongItem } from './RecommendSongItem'
import { FeatureCardData, RecommendSongData } from '../common/HomeData'
import { promptAction } from '@kit.ArkUI'

@Component
export struct HomeTab {
  @Prop topPadding: number = 10
  @Prop featureCards: FeatureCardData[] = []
  @Prop recommendGroups: RecommendSongData[][] = []
  @Prop recommendGroupHeight: number = 220
  @Prop recommendPageIndex: number = 0
  @Prop favoriteBackendIds: number[] = []
  onOpenDrawer: () => void = () => {}
  onPageChange: (index: number) => void = () => {}
  onNavigateToPlaylist: (playlistId: number) => void = () => {}
  onPlaySong: (song: RecommendSongData) => void = () => {}
  onFollowSong: (backendId: number) => void = () => {}
  onPersonalRoaming: () => void = () => {}

  build() {
    Stack({ alignContent: Alignment.Top }) {
      Column() {
        Scroll() {
          Column() {
            Blank(this.topPadding + 44)
            this.buildFeatureCardsSection()
            this.buildRecommendSection()
            Blank(40)
          }
        }
        .scrollable(ScrollDirection.Vertical)
        .scrollBar(BarState.Off)
        .layoutWeight(1)
        .width('100%')
      }
      .width('100%')
      .height('100%')
      .backgroundColor('#121212')

      TabNavBar({
        title: '鸿蒙悦音',
        topPadding: this.topPadding,
        onMenuClick: () => this.onOpenDrawer()
      })
    }
    .width('100%')
    .layoutWeight(1)
  }

  @Builder
  buildFeatureCardsSection() {
    Column() {
      Row() {
        Text('推荐')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('sys.color.comp_background_list_card'))
      }
      .width('100%')
      .padding({ left: 20, right: 20 })
      .margin({ bottom: 12 })

      Scroll() {
        Row() {
          ForEach(this.featureCards, (card: FeatureCardData, index: number) => {
            FeatureCard({
              title: card.title,
              subtitle: card.subtitle,
              bgColor: card.bgColor,
              icon: card.icon,
              coverUrl: card.coverUrl ?? '',
              onCardClick: () => {
                if (card.action === 'roaming') {
                  this.onPersonalRoaming()
                } else if (card.playlistId !== undefined) {
                  this.onNavigateToPlaylist(card.playlistId)
                } else {
                  promptAction.showToast({ message: card.title + '（即将上线）' })
                }
              }
            })
            .margin({ right: index < this.featureCards.length - 1 ? 12 : 0 })
          })
        }
        .padding({ left: 20, right: 20 })
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .height(152)
      .margin({ bottom: 28 })
    }
  }

  @Builder
  buildRecommendSection() {
    Column() {
      Row() {
        Text('根据你的喜好推荐')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('sys.color.comp_background_list_card'))

        Blank()

        Row() {
          Text('更多')
            .fontSize(13)
            .fontColor('#999999')
          Image($rawfile('icon_search.svg'))
            .width(12).height(12)
            .fillColor('#999999')
            .margin({ left: 2 })
        }
      }
      .width('100%')
      .padding({ left: 20, right: 20 })
      .margin({ bottom: 12 })

      if (this.recommendGroups.length > 0) {
        Swiper() {
          ForEach(this.recommendGroups, (group: RecommendSongData[], _: number) => {
            Column() {
              ForEach(group, (song: RecommendSongData, songIndex: number) => {
                RecommendSongItem({
                  title: song.title,
                  artist: song.artist,
                  coverColor: song.coverColor,
                  coverUrl: song.coverUrl ?? '',
                  isFollowed: song.backendId !== undefined && this.favoriteBackendIds.indexOf(song.backendId) >= 0,
                  onItemClick: () => {
                    this.onPlaySong(song)
                  },
                  onFollowClick: () => {
                    if (song.backendId !== undefined) {
                      this.onFollowSong(song.backendId)
                    }
                  }
                })
                if (songIndex < group.length - 1) {
                  Divider().color('#333333').strokeWidth(0.5).margin({ left: 76, right: 16 })
                }
              })
            }
            .width('100%')
            .padding({ top: 4, bottom: 4 })
          })
        }
        .loop(false)
        .indicator(false)
        .width('100%')
        .height(this.recommendGroupHeight)
        .onChange((index: number) => this.onPageChange(index))
        .margin({ bottom: 12 })

        Row() {
          ForEach(this.recommendGroups, (_: RecommendSongData[], index: number) => {
            Column()
              .width(index === this.recommendPageIndex ? 16 : 6)
              .height(6).borderRadius(3)
              .backgroundColor(index === this.recommendPageIndex ? '#EC4141' : '#555555')
              .margin({ left: index > 0 ? 6 : 0 })
          })
        }
        .width('100%')
        .justifyContent(FlexAlign.Center)
      }
    }
  }
}

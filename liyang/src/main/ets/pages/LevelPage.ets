/**
 * LevelPage — 等级中心
 *
 * 显示当前等级徽章 + 进度条 + 升级信息 + 完整等级表
 */
import { MiniPlayerBar } from '../components/MiniPlayerBar'
import { PlaylistDrawer } from '../components/PlaylistDrawer'
import { NetworkService, UserProfileApiData } from '../service/NetworkService'
import { hilog } from '@kit.PerformanceAnalysisKit'
import { promptAction } from '@kit.ArkUI'

const DOMAIN = 0x0015
const TAG = 'LevelPage'

const LEVEL_TITLES: string[] = [
  '', '入门', '新手', '听众', '爱好者', '乐迷',
  '发烧友', '达人', '大师', '精英', '长老',
  '传说', '神话', '至尊', '永恒'
]

const LEVEL_THRESHOLDS: number[] = [0, 0, 10, 30, 60, 100, 200, 400, 800, 1500, 2500, 4000, 6000, 9000, 13000]

@Component
export struct LevelPage {
  pathStack: NavPathStack = new NavPathStack()
  @State level: number = 1
  @State listenHours: number = 0
  @State hoursToNext: number = 0
  @State playlistDrawerVisible: boolean = false
  @State loading: boolean = true

  aboutToAppear(): void {
    this.loadData()
  }

  private async loadData(): Promise<void> {
    this.loading = true
    try {
      const resp = await NetworkService.getMyProfile()
      if (resp && resp.code === 200 && resp.data) {
        this.level = resp.data.level ?? 1
        this.listenHours = resp.data.listenHours ?? 0
        this.hoursToNext = resp.data.hoursToNextLevel ?? 0
      }
    } catch (e) {
      hilog.warn(DOMAIN, TAG, 'loadData failed')
    } finally {
      this.loading = false
    }
  }

  private getProgress(): number {
    const current = LEVEL_THRESHOLDS[this.level]
    const next = this.level < 14 ? LEVEL_THRESHOLDS[this.level + 1] : current + 1000
    if (next <= current) return 100
    return Math.min(100, ((this.listenHours - current) / (next - current)) * 100)
  }

  build() {
    Stack({ alignContent: Alignment.Top }) {
      Column() {
        Scroll() {
          Column() {
            Blank(46)

            this.buildBadge()

            this.buildProgress()

            this.buildLevelTable()

            Blank(68)
          }
          .width('100%')
        }
        .scrollable(ScrollDirection.Vertical)
        .scrollBar(BarState.Off)
        .layoutWeight(1)
        .width('100%')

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
          .width(22)
          .height(22)
          .fillColor('#FFFFFF')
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
  buildBadge() {
    Column() {
      Column() {
        Text('Lv.' + this.level.toString())
          .fontSize(28)
          .fontWeight(FontWeight.Bold)
          .fontColor('#D4AF37')
          .margin({ bottom: 4 })

        Text(LEVEL_TITLES[this.level] || '')
          .fontSize(16)
          .fontColor('rgba(212,175,55,0.8)')
      }
      .width(120)
      .height(120)
      .borderRadius(60)
      .border({ width: 3, color: 'rgba(212,175,55,0.3)' })
      .backgroundColor('rgba(212,175,55,0.08)')
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
      .margin({ top: 40, bottom: 24 })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Center)
  }

  @Builder
  buildProgress() {
    Column() {
      if (this.level >= 14) {
        Text('已达最高等级')
          .fontSize(14)
          .fontColor('#D4AF37')
          .margin({ bottom: 8 })
      } else {
        Text('距下一级还需 ' + this.hoursToNext.toFixed(1) + ' 小时')
          .fontSize(14)
          .fontColor('rgba(255,255,255,0.7)')
          .margin({ bottom: 8 })
      }

      Row() {
        Row() {
        }
        .width(this.getProgress() + '%')
        .height(8)
        .borderRadius(4)
        .linearGradient({
          angle: 90,
          colors: [['#B8860B', 0.0], ['#D4AF37', 0.5], ['#FFD700', 1.0]]
        })

        Row() {
        }
        .layoutWeight(1)
        .height(8)
        .borderRadius(4)
        .backgroundColor('rgba(255,255,255,0.1)')
      }
      .width('100%')
      .height(8)
      .borderRadius(4)

      Row() {
        Text(LEVEL_THRESHOLDS[this.level].toString() + 'h')
          .fontSize(11)
          .fontColor('rgba(255,255,255,0.4)')
        Blank()
        Text(this.level < 14 ? LEVEL_THRESHOLDS[this.level + 1].toString() + 'h' : '∞')
          .fontSize(11)
          .fontColor('rgba(255,255,255,0.4)')
      }
      .width('100%')
      .margin({ top: 4 })

      Text('累计听歌 ' + this.listenHours.toFixed(1) + ' 小时')
        .fontSize(13)
        .fontColor('rgba(255,255,255,0.5)')
        .margin({ top: 12 })
    }
    .width('100%')
    .padding({ left: 24, right: 24 })
    .margin({ bottom: 32 })
  }

  @Builder
  buildLevelTable() {
    Column() {
      Text('全部等级')
        .fontSize(17)
        .fontWeight(600)
        .fontColor('#FFFFFF')
        .margin({ bottom: 16 })

      Column() {
        ForEach(this.getLevelData(), (item: LevelDataItem) => {
          Row() {
            Text('Lv.' + item.level.toString())
              .fontSize(14)
              .fontWeight(this.level === item.level ? FontWeight.Bold : FontWeight.Normal)
              .fontColor(this.level === item.level ? '#D4AF37' : 'rgba(255,255,255,0.7)')
              .width(60)

            Text(item.title)
              .fontSize(14)
              .fontColor(this.level === item.level ? '#D4AF37' : 'rgba(255,255,255,0.5)')
              .layoutWeight(1)

            Text(item.threshold.toString() + 'h')
              .fontSize(13)
              .fontColor(this.level === item.level ? '#D4AF37' : 'rgba(255,255,255,0.3)')
          }
          .width('100%')
          .height(36)
          .padding({ left: 12, right: 12 })
          .borderRadius(6)
          .backgroundColor(this.level === item.level ? 'rgba(212,175,55,0.08)' : Color.Transparent)
          .alignItems(VerticalAlign.Center)
        })
      }
      .width('100%')
    }
    .width('100%')
    .padding({ left: 24, right: 24 })
  }

  private getLevelData(): LevelDataItem[] {
    const result: LevelDataItem[] = []
    for (let i = 1; i <= 14; i++) {
      result.push({ level: i, title: LEVEL_TITLES[i] || '', threshold: LEVEL_THRESHOLDS[i] })
    }
    return result
  }
}

interface LevelDataItem {
  level: number
  title: string
  threshold: number
}

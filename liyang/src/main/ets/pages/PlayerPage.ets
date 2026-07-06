/**
 * PlayerPage — 全屏播放页（浅色主题 · 轻奢极简）
 *
 * 布局（从上至下）：
 *   状态栏占位 44vp
 *   导航栏：返回 + 标题居中 + 分享
 *   黑胶唱片区（点击 → 歌词覆盖层，歌词左滑 → 切回）
 *   歌曲信息区：歌名 + VIP + 爱心 + 评论 / 歌手 + 关注
 *   进度条：Slider + 时间 / 音质 / 总时长
 *   主播放控制：随机 | 上一曲 | 播放暂停 | 下一曲 | 列表
 *   底部辅助功能栏：4 图标均分
 */

import { AudioService, AudioState } from '../service/AudioService'
import { LyricsView, LyricsParser, LrcLine } from '../components/LyricsView'
import { Song } from '../model/Song'
import { fileIo } from '@kit.CoreFileKit'
import { hilog } from '@kit.PerformanceAnalysisKit'

const DOMAIN = 0x000C
const TAG = 'PlayerPage'

const BG_PAGE = '#E9EDF1'
const TEXT_PRIMARY = '#2C2C2C'
const TEXT_SECONDARY = '#666666'
const TEXT_TERTIARY = '#999999'
const ICON_MAIN = '#5A5A5A'
const PROGRESS_TRACK = '#D1D5DB'
const PROGRESS_HIGHLIGHT = '#333333'
const TAG_BG = '#E5E7EB'
const VINYL_PLATE = '#1F1F1F'
const VINYL_RING = '#C9CDD2'
const TONEARM = '#B0B4BA'

@Component
export struct PlayerPage {
  pathStack: NavPathStack = new NavPathStack()

  @State songTitle: string = ''
  @State songArtist: string = ''
  @State isPlaying: boolean = false
  @State currentTime: number = 0
  @State duration: number = 0
  @State isSeeking: boolean = false
  @State showLyrics: boolean = false
  @State isLiked: boolean = false
  @State lyricLines: LrcLine[] = []
  @State coverPath: string = ''

  private currentSong: Song | null = null
  private stateHandler: ((state: AudioState) => void) | null = null
  private progressHandler: ((t: number, d: number) => void) | null = null

  aboutToAppear(): void {
    hilog.info(DOMAIN, TAG, 'PlayerPage aboutToAppear')
    this.setupListeners()
    this.syncFromCurrentState()
  }

  aboutToDisappear(): void {
    hilog.info(DOMAIN, TAG, 'PlayerPage aboutToDisappear')
    this.cleanupListeners()
  }

  private setupListeners(): void {
    this.stateHandler = (state: AudioState) => {
      this.onAudioStateChange(state)
    }
    this.progressHandler = (t: number, d: number) => {
      if (d > 0) {
        this.duration = d
      }
      if (!this.isSeeking) {
        this.currentTime = t
      }
    }
    AudioService.addStateListener(this.stateHandler)
    AudioService.addProgressListener(this.progressHandler)
  }

  private cleanupListeners(): void {
    if (this.stateHandler !== null) {
      AudioService.removeStateListener(this.stateHandler)
      this.stateHandler = null
    }
    if (this.progressHandler !== null) {
      AudioService.removeProgressListener(this.progressHandler)
      this.progressHandler = null
    }
  }

  private syncFromCurrentState(): void {
    const state = AudioService.getState()
    this.isPlaying = (state === AudioState.PLAYING)
    const song = AudioService.getCurrentSong()
    if (song !== null) {
      this.currentSong = song
      this.songTitle = song.title
      this.songArtist = song.artist
      this.coverPath = song.coverUrl
      this.duration = AudioService.getDuration()
      this.loadLyrics(song)
    }
  }

  private onAudioStateChange(state: AudioState): void {
    this.isPlaying = (state === AudioState.PLAYING)
    if (state === AudioState.LOADING) {
      this.loadCurrentSong()
    }
  }

  private loadCurrentSong(): void {
    const song = AudioService.getCurrentSong()
    if (song === null) {
      return
    }
    this.currentSong = song
    this.songTitle = song.title
    this.songArtist = song.artist
    this.coverPath = song.coverUrl
    this.duration = AudioService.getDuration()
    this.loadLyrics(song)
    this.showLyrics = false
  }

  private loadLyrics(song: Song): void {
    const lastDot = song.filePath.lastIndexOf('.')
    const lrcPath = lastDot > 0
      ? `${song.filePath.substring(0, lastDot)}.lrc`
      : `${song.filePath}.lrc`
    try {
      const content = fileIo.readTextSync(lrcPath)
      this.lyricLines = LyricsParser.parse(content)
      hilog.info(DOMAIN, TAG, 'Lyrics loaded: %{public}d lines', this.lyricLines.length)
    } catch (err) {
      this.lyricLines = []
    }
  }

  private formatTime(ms: number): string {
    if (ms <= 0 || isNaN(ms)) {
      return '00:00'
    }
    const totalSec = Math.floor(ms / 1000)
    const min = Math.floor(totalSec / 60)
    const sec = totalSec % 60
    const minStr = min < 10 ? `0${min}` : `${min}`
    const secStr = sec < 10 ? `0${sec}` : `${sec}`
    return `${minStr}:${secStr}`
  }

  build() {
    Column() {
      Row()
        .width('100%')
        .height(44)

      this.buildNavBar()

      Scroll() {
        Column() {
          this.buildRecordArea()
          this.buildSongInfo()
          this.buildProgressBar()
          this.buildMainControls()
          this.buildBottomAuxBar()
        }
        .width('100%')
        .padding({ bottom: 24 })
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .scrollable(ScrollDirection.Vertical)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(BG_PAGE)
  }

  // ==================== 导航栏 ====================

  @Builder
  buildNavBar() {
    Row() {
      Button() {
        Image($rawfile('icon_back.svg'))
          .width(24)
          .height(24)
          .fillColor(ICON_MAIN)
      }
      .width(36)
      .height(36)
      .backgroundColor(Color.Transparent)
      .onClick(() => {
        if (this.pathStack !== null && this.pathStack !== undefined) {
          this.pathStack.pop()
        }
      })

      Text('歌曲')
        .fontSize(16)
        .fontColor(TEXT_PRIMARY)
        .layoutWeight(1)
        .textAlign(TextAlign.Center)

      Button() {
        Image($rawfile('icon_share.svg'))
          .width(24)
          .height(24)
          .fillColor(ICON_MAIN)
      }
      .width(36)
      .height(36)
      .backgroundColor(Color.Transparent)
    }
    .width('100%')
    .height(44)
    .padding({ left: 16, right: 16 })
    .alignItems(VerticalAlign.Center)
  }

  // ==================== 黑胶唱片 / 歌词 ====================

  @Builder
  buildRecordArea() {
    Stack() {
      Column() {
        Stack({ alignContent: Alignment.Center }) {
          // === 黑胶唱片主体 ===
          Stack({ alignContent: Alignment.Center }) {
            // 外圈金属边框
            Circle({ width: 290, height: 290 })
              .fill(Color.Transparent)
              .stroke({ width: 2, color: VINYL_RING })

            // 黑色盘面
            Circle({ width: 286, height: 286 })
              .fill(VINYL_PLATE)

            // 同心圆凹槽纹理
            Circle({ width: 256, height: 256 })
              .fill(Color.Transparent)
              .stroke({ width: 0.5, color: '#3A3A3A' })
            Circle({ width: 222, height: 222 })
              .fill(Color.Transparent)
              .stroke({ width: 0.5, color: '#3A3A3A' })
            Circle({ width: 188, height: 188 })
              .fill(Color.Transparent)
              .stroke({ width: 0.5, color: '#3A3A3A' })
            Circle({ width: 154, height: 154 })
              .fill(Color.Transparent)
              .stroke({ width: 0.5, color: '#3A3A3A' })
            Circle({ width: 122, height: 122 })
              .fill(Color.Transparent)
              .stroke({ width: 0.5, color: '#3A3A3A' })

            // 中心封面装饰环
            Circle({ width: 90, height: 90 })
              .fill(Color.Transparent)
              .stroke({ width: 6, color: '#D4D4D4' })

            // 中心专辑封面
            if (this.coverPath.length > 0) {
              Image(this.coverPath)
                .width(78)
                .height(78)
                .borderRadius(39)
                .objectFit(ImageFit.Cover)
            } else {
              Image($rawfile('icon_cover_placeholder.svg'))
                .width(60)
                .height(60)
                .fillColor(TEXT_TERTIARY)
            }
          }
          .width(290)
          .height(290)

          // === 唱臂组件（叠加在唱片右上） ===
          // 唱臂底座
          Circle({ width: 16, height: 16 })
            .fill(TONEARM)
            .position({ x: 292, y: 40 })

          // 唱臂杆
          Rect()
            .width(3)
            .height(112)
            .radius(1.5)
            .fill(TONEARM)
            .position({ x: 290, y: -42 })
            .rotate({ angle: -30, centerX: '50%', centerY: '100%' })

          // 唱头
          Rect()
            .width(16)
            .height(6)
            .radius(1.5)
            .fill('#9A9EA4')
            .position({ x: 178, y: 58 })
            .rotate({ angle: -30 })
        }
        .width('100%')
        .height(330)
        .onClick(() => {
          if (this.lyricLines.length > 0) {
            this.showLyrics = true
          }
        })
      }
      .width('100%')

      // 歌词覆盖层
      if (this.showLyrics) {
        Column() {
          Row() {
            Text('歌词')
              .fontSize(14)
              .fontColor(TEXT_SECONDARY)
            Blank()
            Text('<  滑动返回')
              .fontSize(12)
              .fontColor(TEXT_TERTIARY)
          }
          .width('100%')
          .padding({ left: 32, right: 32, top: 16, bottom: 8 })

          LyricsView({
            lyrics: this.lyricLines,
            currentTime: this.currentTime
          })
        }
        .width('100%')
        .height(330)
        .backgroundColor(BG_PAGE)
        .gesture(
          PanGesture({ direction: PanDirection.Horizontal, distance: 50 })
            .onActionEnd((event: GestureEvent) => {
              if (event.offsetX < -40) {
                this.showLyrics = false
              }
            })
        )
      }
    }
    .width('100%')
    .padding({ top: 64 })
  }

  // ==================== 歌曲信息区 ====================

  @Builder
  buildSongInfo() {
    Column() {
      // 上行：歌名 + VIP + 爱心 + 评论
      Row() {
        Text(this.songTitle || '未知歌曲')
          .fontSize(18)
          .fontWeight(600)
          .fontColor(TEXT_PRIMARY)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })

        Blank(8)

        Text('VIP')
          .fontSize(12)
          .fontColor(TEXT_SECONDARY)
          .padding({ left: 8, right: 8, top: 2, bottom: 2 })
          .borderRadius(4)
          .backgroundColor(TAG_BG)

        Blank()

        Button() {
          Image($rawfile('icon_heart_outline.svg'))
            .width(22)
            .height(22)
        }
        .width(28)
        .height(28)
        .backgroundColor(Color.Transparent)
        .onClick(() => {
          this.isLiked = !this.isLiked
        })

        Blank(8)

        Button() {
          Image($rawfile('icon_comment_outline.svg'))
            .width(22)
            .height(22)
        }
        .width(28)
        .height(28)
        .backgroundColor(Color.Transparent)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      // 下行：歌手 + 关注
      Row() {
        Text(this.songArtist || '未知歌手')
          .fontSize(14)
          .fontColor(TEXT_SECONDARY)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })

        Blank(10)

        Text('关注')
          .fontSize(12)
          .fontColor(TEXT_SECONDARY)
          .padding({ left: 10, right: 10, top: 2, bottom: 2 })
          .borderRadius(10)
          .border({ width: 1, color: '#CCCCCC' })
      }
      .width('100%')
      .margin({ top: 10 })
    }
    .width('100%')
    .padding({ left: 32, right: 32, top: 36 })
  }

  // ==================== 进度条区域 ====================

  @Builder
  buildProgressBar() {
    Column() {
      Slider({
        value: this.currentTime,
        min: 0,
        max: this.duration > 0 ? this.duration : 1,
        style: SliderStyle.OutSet
      })
        .width('100%')
        .trackThickness(2)
        .blockSize({ width: 8, height: 8 })
        .blockColor(PROGRESS_HIGHLIGHT)
        .trackColor(PROGRESS_TRACK)
        .selectedColor(PROGRESS_HIGHLIGHT)
        .onChange((value: number, mode: SliderChangeMode) => {
          if (mode === SliderChangeMode.Begin) {
            this.isSeeking = true
          } else if (mode === SliderChangeMode.End || mode === SliderChangeMode.Click) {
            AudioService.seekTo(value)
            this.isSeeking = false
          } else if (mode === SliderChangeMode.Moving) {
            this.currentTime = value
          }
        })

      Row() {
        Text(this.formatTime(this.currentTime))
          .fontSize(12)
          .fontColor(TEXT_TERTIARY)

        Blank()

        Text('标准')
          .fontSize(13)
          .fontColor(TEXT_TERTIARY)

        Blank()

        Text(this.formatTime(this.duration))
          .fontSize(12)
          .fontColor(TEXT_TERTIARY)
      }
      .width('100%')
      .margin({ top: 10 })
    }
    .width('100%')
    .padding({ left: 32, right: 32, top: 24 })
  }

  // ==================== 主播放控制栏 ====================

  @Builder
  buildMainControls() {
    Column() {
      Row() {
        // 随机播放
        Button() {
          Image($rawfile('icon_shuffle.svg'))
            .width(28)
            .height(28)
        }
        .width(36)
        .height(36)
        .backgroundColor(Color.Transparent)

        Blank()

        // 上一曲
        Button() {
          Image($rawfile('icon_previous.svg'))
            .width(32)
            .height(32)
            .fillColor(ICON_MAIN)
        }
        .width(40)
        .height(40)
        .backgroundColor(Color.Transparent)
        .onClick(() => {
          AudioService.playPrevious()
        })

        Blank()

        // 播放 / 暂停
        Button() {
          if (this.isPlaying) {
            Image($rawfile('icon_pause.svg'))
              .width(32)
              .height(32)
              .fillColor(ICON_MAIN)
          } else {
            Image($rawfile('icon_play.svg'))
              .width(32)
              .height(32)
              .fillColor(ICON_MAIN)
          }
        }
        .width(48)
        .height(48)
        .borderRadius(24)
        .backgroundColor('#DFE3E8')
        .onClick(() => {
          if (AudioService.getState() === AudioState.PLAYING) {
            AudioService.pause()
          } else {
            AudioService.play()
          }
        })

        Blank()

        // 下一曲
        Button() {
          Image($rawfile('icon_next.svg'))
            .width(32)
            .height(32)
            .fillColor(ICON_MAIN)
        }
        .width(40)
        .height(40)
        .backgroundColor(Color.Transparent)
        .onClick(() => {
          AudioService.playNext()
        })

        Blank()

        // 播放列表
        Button() {
          Image($rawfile('icon_playlist.svg'))
            .width(28)
            .height(28)
            .fillColor(ICON_MAIN)
        }
        .width(36)
        .height(36)
        .backgroundColor(Color.Transparent)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      // 提示气泡
      Text('已切换至下一曲')
        .fontSize(12)
        .fontColor(TEXT_SECONDARY)
        .padding({ left: 12, right: 12, top: 6, bottom: 6 })
        .borderRadius(16)
        .backgroundColor(TAG_BG)
        .opacity(0) // 默认隐藏，切歌时动画显示
        .margin({ top: 12 })
    }
    .width('100%')
    .padding({ left: 32, right: 32, top: 28 })
  }

  // ==================== 底部辅助功能栏 ====================

  @Builder
  buildBottomAuxBar() {
    Row() {
      Button() {
        Image($rawfile('icon_comment_outline.svg'))
          .width(24)
          .height(24)
      }
      .width(36)
      .height(36)
      .backgroundColor(Color.Transparent)

      Blank()

      Button() {
        Image($rawfile('icon_heart_outline.svg'))
          .width(24)
          .height(24)
      }
      .width(36)
      .height(36)
      .backgroundColor(Color.Transparent)
      .onClick(() => {
        this.isLiked = !this.isLiked
      })

      Blank()

      Button() {
        Image($rawfile('icon_download.svg'))
          .width(24)
          .height(24)
          .fillColor(ICON_MAIN)
      }
      .width(36)
      .height(36)
      .backgroundColor(Color.Transparent)

      Blank()

      Button() {
        Image($rawfile('icon_share.svg'))
          .width(24)
          .height(24)
          .fillColor(ICON_MAIN)
      }
      .width(36)
      .height(36)
      .backgroundColor(Color.Transparent)
    }
    .width('100%')
    .padding({ left: 48, right: 48, top: 36 })
  }
}

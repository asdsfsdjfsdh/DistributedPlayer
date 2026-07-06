/**
 * PlayerPage — 全屏播放页
 *
 * 布局：
 *   顶部导航栏（返回 + 歌名/歌手）
 *   中部内容区（Tab 切换：封面 / 歌词）
 *   底部控制区（进度条 + PlayControlBar）
 *
 * 通过 NavPathStack pushPathByName('PlayerPage') 进入
 * 状态从 AudioService 单例获取，独立监听回调更新 UI
 */
import { AudioService, AudioState } from '../service/AudioService'
import { PlayControlBar } from '../components/PlayControlBar'
import { LyricsView, LyricsParser, LrcLine } from '../components/LyricsView'
import { Song } from '../model/Song'
import { fileIo } from '@kit.CoreFileKit'
import { hilog } from '@kit.PerformanceAnalysisKit'

const DOMAIN = 0x000C
const TAG = 'PlayerPage'

const BG_DARK: string = '#1A1A1A'
const TEXT_PRIMARY: string = '#FFFFFF'
const TEXT_SECONDARY: string = '#B3B3B3'
const RED_PRIMARY: string = '#EC4141'
const BORDER_LIGHT: string = '#333333'

@Component
export struct PlayerPage {
  /** NavPathStack，由 navDestinationBuilder 传入，用于 pop 返回 */
  pathStack: NavPathStack = new NavPathStack()
  @State songTitle: string = ''
  @State songArtist: string = ''
  @State songAlbum: string = ''
  @State isPlaying: boolean = false
  @State currentTime: number = 0
  @State duration: number = 0
  @State currentView: number = 0          // 0=封面, 1=歌词
  @State isSeeking: boolean = false
  @State lyricLines: LrcLine[] = []
  @State coverRotation: number = 0
  /** 封面图路径（为空时使用占位图） */
  @State coverPath: string = ''

  /** 当前歌曲引用（用于歌词加载） */
  private currentSong: Song | null = null

  /** AudioService 回调引用，用于 aboutToDisappear 时移除 */
  private stateHandler: ((state: AudioState) => void) | null = null
  private progressHandler: ((t: number, d: number) => void) | null = null
  /** 旋转动画定时器 */
  private rotationTimer: number = -1

  aboutToAppear(): void {
    hilog.info(DOMAIN, TAG, 'PlayerPage aboutToAppear')
    this.setupListeners()
    this.loadCurrentSong()
  }

  aboutToDisappear(): void {
    hilog.info(DOMAIN, TAG, 'PlayerPage aboutToDisappear')
    this.cleanupListeners()
    this.stopCoverRotation()
  }

  private setupListeners(): void {
    this.stateHandler = (state: AudioState) => {
      this.onAudioStateChange(state)
    }
    this.progressHandler = (t: number, d: number) => {
      this.duration = d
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

  private onAudioStateChange(state: AudioState): void {
    this.isPlaying = (state === AudioState.PLAYING)
    if (state === AudioState.PLAYING) {
      this.startCoverRotation()
    } else if (state === AudioState.PAUSED || state === AudioState.STOPPED ||
      state === AudioState.IDLE || state === AudioState.ERROR) {
      this.stopCoverRotation()
    } else if (state === AudioState.LOADING) {
      this.stopCoverRotation()
      this.coverRotation = 0
      this.loadCurrentSong()
    }
  }

  private loadCurrentSong(): void {
    const song = AudioService.getCurrentSong()
    if (song === null) {
      hilog.warn(DOMAIN, TAG, 'No current song')
      return
    }
    this.currentSong = song
    this.songTitle = song.title
    this.songArtist = song.artist
    this.songAlbum = song.album
    this.coverPath = song.coverUrl
    this.duration = AudioService.getDuration()
    this.loadLyrics(song)
  }

  private loadLyrics(song: Song): void {
    const lastDot = song.filePath.lastIndexOf('.')
    const lrcPath = lastDot > 0
      ? `${song.filePath.substring(0, lastDot)}.lrc`
      : `${song.filePath}.lrc`

    try {
      const content = fileIo.readTextSync(lrcPath)
      this.lyricLines = LyricsParser.parse(content)
      hilog.info(DOMAIN, TAG, 'Loaded lyrics for %{public}s (%{public}d lines)', song.title, this.lyricLines.length)
    } catch (err) {
      hilog.info(DOMAIN, TAG, 'No lyrics file for %{public}s', song.title)
      this.lyricLines = []
    }
  }

  // ==================== 封面旋转动画 ====================

  private startCoverRotation(): void {
    if (this.rotationTimer !== -1) {
      return
    }
    this.rotationTimer = setInterval(() => {
      this.coverRotation = (this.coverRotation + 1) % 360
    }, 50)
  }

  private stopCoverRotation(): void {
    if (this.rotationTimer !== -1) {
      clearInterval(this.rotationTimer)
      this.rotationTimer = -1
    }
  }

  // ==================== 工具方法 ====================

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
      // ==================== 顶部导航栏 ====================
      this.buildTopBar()

      // ==================== 中部内容区 ====================
      Column() {
        if (this.currentView === 0) {
          this.buildCoverView()
        } else {
          this.buildLyricsView()
        }
      }
      .layoutWeight(1)
      .width('100%')

      // ==================== Tab 切换 ====================
      this.buildTabSwitcher()

      // ==================== 进度条 ====================
      this.buildProgressBar()

      // ==================== 播放控制按钮 ====================
      PlayControlBar({
        isPlaying: this.isPlaying,
        onTogglePlay: () => {
          if (AudioService.getState() === AudioState.PLAYING) {
            AudioService.pause()
          } else {
            AudioService.play()
          }
        },
        onPrevious: () => {
          AudioService.playPrevious()
        },
        onNext: () => {
          AudioService.playNext()
        }
      })
      .margin({ bottom: 20 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(BG_DARK)
  }

  // ==================== Builder ====================

  @Builder
  buildTopBar() {
    Row() {
      // 返回按钮
      Button() {
        Image($rawfile('icon_back.svg'))
          .width(20)
          .height(20)
          .fillColor(TEXT_SECONDARY)
      }
      .width(36)
      .height(36)
      .backgroundColor(Color.Transparent)
      .onClick(() => {
        if (this.pathStack !== null && this.pathStack !== undefined) {
          this.pathStack.pop()
        }
      })

      // 歌名 + 歌手
      Column() {
        Text(this.songTitle || '未知歌曲')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor(TEXT_PRIMARY)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })

        if (this.songArtist.length > 0 || this.songAlbum.length > 0) {
          Text(this.songArtist + (this.songAlbum ? ' · ' + this.songAlbum : ''))
            .fontSize(12)
            .fontColor(TEXT_SECONDARY)
            .margin({ top: 2 })
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
      }
      .alignItems(HorizontalAlign.Center)
      .layoutWeight(1)
      .padding({ left: 12, right: 12 })
    }
    .width('100%')
    .height(48)
    .padding({ left: 8, right: 8 })
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  buildCoverView() {
    Column() {
      // 封面图（带旋转动画）
      if (this.coverPath.length > 0) {
        Image(this.coverPath)
          .width(280)
          .height(280)
          .borderRadius(24)
          .rotate({ angle: this.coverRotation })
          .objectFit(ImageFit.Cover)
      } else {
        Image($rawfile('icon_cover_placeholder.svg'))
          .width(280)
          .height(280)
          .borderRadius(24)
          .rotate({ angle: this.coverRotation })
      }

      Blank(24)

      // 歌名
      Text(this.songTitle || '未知歌曲')
        .fontSize(22)
        .fontWeight(FontWeight.Bold)
        .fontColor(TEXT_PRIMARY)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })

      // 歌手
      Text(this.songArtist || '未知歌手')
        .fontSize(14)
        .fontColor(TEXT_SECONDARY)
        .margin({ top: 8 })
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }

  @Builder
  buildLyricsView() {
    LyricsView({
      lyrics: this.lyricLines,
      currentTime: this.currentTime
    })
  }

  @Builder
  buildTabSwitcher() {
    Row() {
      Text('封面')
        .fontSize(14)
        .fontColor(this.currentView === 0 ? RED_PRIMARY : TEXT_SECONDARY)
        .fontWeight(this.currentView === 0 ? FontWeight.Bold : FontWeight.Normal)
        .padding({ left: 16, right: 16, top: 6, bottom: 6 })
        .onClick(() => {
          this.currentView = 0
        })

      Divider()
        .vertical(true)
        .height(14)
        .color(BORDER_LIGHT)
        .margin({ left: 4, right: 4 })

      Text('歌词')
        .fontSize(14)
        .fontColor(this.currentView === 1 ? RED_PRIMARY : TEXT_SECONDARY)
        .fontWeight(this.currentView === 1 ? FontWeight.Bold : FontWeight.Normal)
        .padding({ left: 16, right: 16, top: 6, bottom: 6 })
        .onClick(() => {
          this.currentView = 1
        })
    }
    .width('100%')
    .padding({ bottom: 12 })
    .justifyContent(FlexAlign.Center)
  }

  @Builder
  buildProgressBar() {
    Column() {
      Slider({
        value: this.currentTime,
        min: 0,
        max: this.duration > 0 ? this.duration : 100,
        step: 1000,
        style: SliderStyle.OutSet
      })
        .width('90%')
        .blockColor(RED_PRIMARY)
        .trackColor('#444444')
        .selectedColor(RED_PRIMARY)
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

      // 时间标签
      Row() {
        Text(this.formatTime(this.currentTime))
          .fontSize(12)
          .fontColor(TEXT_SECONDARY)

        Blank()

        Text(this.formatTime(this.duration))
          .fontSize(12)
          .fontColor(TEXT_SECONDARY)
      }
      .width('90%')
      .margin({ top: 4, bottom: 16 })
    }
    .width('100%')
  }
}
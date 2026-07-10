/**
 * PlayerPage — 全屏播放页（深色主题 · 网易云红风格）
 *
 * 布局（从上至下）：
 *   状态栏占位
 *   导航栏：返回 + 标题居中 + 分享
 *   黑胶唱片区（放大封面 + 微红辉光，点击→歌词，左滑↩）
 *   歌曲信息区：歌名 + VIP + 爱心 + 评论 / 歌手 + 关注
 *   进度条：暗色轨道 + 网易红高亮
 *   主播放控制：弱化辅键 + 红底播放钮为核心焦点
 *   底部辅助功能栏
 */

import { AudioService, AudioState } from '../service/AudioService'
import { LyricsView, LyricsParser, LrcLine } from '../components/LyricsView'
import { CachedImage } from '../components/CachedImage'
import { PlaylistDrawer } from '../components/PlaylistDrawer'
import { SpeedDialog } from '../components/SpeedDialog'
import { LyricsCacheService } from '../service/LyricsCacheService'
import { NetworkService } from '../service/NetworkService'
import { AuthService } from '../service/AuthService'
import { DatabaseService } from '../service/DatabaseService'
import { Favorite } from '../model/Favorite'
import { Song } from '../model/Song'
import { hilog } from '@kit.PerformanceAnalysisKit'
import { promptAction } from '@kit.ArkUI'

const DOMAIN = 0x000C
const TAG = 'PlayerPage'

const BG_PAGE = '#0B0808'
const TEXT_PRIMARY = '#E8E8E8'
const TEXT_SECONDARY = '#999999'
const TEXT_TERTIARY = '#666666'
const ICON_MAIN = '#AAAAAA'
const ICON_AUX = '#777777'
const RED_ACCENT = '#C20C0C'
const PROGRESS_TRACK = '#222222'
const PROGRESS_HIGHLIGHT = '#C20C0C'
const TAG_BG = '#222222'
const VINYL_PLATE = '#1A1A1A'
const VINYL_GROOVE = '#2A2A2A'
const VINYL_RING = '#444444'
const TONEARM = '#777777'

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
  @State favoriteLoading: boolean = false
  @State lyricLines: LrcLine[] = []
  @State coverPath: string = ''
  @State discRotation: number = 0
  @State playlistDrawerVisible: boolean = false
  @State playbackSpeed: number = 1.0

  private currentSong: Song | null = null
  private stateHandler: ((state: AudioState) => void) | null = null
  private progressHandler: ((t: number, d: number) => void) | null = null
  private rotationTimer: number = -1

  private speedDialogController: CustomDialogController = new CustomDialogController({
    builder: SpeedDialog({
      onSelect: (speed: number): void => { this.onSpeedSelected(speed) }
    }),
    autoCancel: true,
    alignment: DialogAlignment.Center,
    customStyle: true
  })

  aboutToAppear(): void {
    hilog.info(DOMAIN, TAG, 'PlayerPage aboutToAppear')
    this.playbackSpeed = AudioService.getSpeed()
    this.setupListeners()
    this.syncFromCurrentState()
  }

  aboutToDisappear(): void {
    hilog.info(DOMAIN, TAG, 'PlayerPage aboutToDisappear')
    this.cleanupListeners()
    this.stopDiscRotation()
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
    if (this.isPlaying) {
      this.startDiscRotation()
    }
    const song = AudioService.getCurrentSong()
    if (song !== null) {
      this.currentSong = song
      this.songTitle = song.title
      this.songArtist = song.artist
      this.coverPath = song.coverUrl
      this.duration = AudioService.getDuration()
      this.loadLyrics(song)
      this.checkFavoriteStatus(song)
    }
  }

  private onAudioStateChange(state: AudioState): void {
    this.isPlaying = (state === AudioState.PLAYING)
    if (state === AudioState.PLAYING) {
      this.startDiscRotation()
    } else if (state === AudioState.PAUSED || state === AudioState.STOPPED ||
      state === AudioState.COMPLETED || state === AudioState.IDLE ||
      state === AudioState.ERROR) {
      this.stopDiscRotation()
    }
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
    this.checkFavoriteStatus(song)
  }

  /**
   * 异步查询当前歌曲收藏状态, 优先本地DB, 未命中则从后端同步一次
   */
  private async checkFavoriteStatus(song: Song): Promise<void> {
    const userId = AuthService.getUserId()
    if (userId <= 0) {
      this.isLiked = false
      return
    }
    const backendId = this.extractBackendId(song)
    if (backendId < 0) {
      this.isLiked = false
      return
    }
    // 1. 本地DB先查
    try {
      const localFav = await DatabaseService.isFavorite(userId, `online_${backendId}`)
      if (localFav) {
        this.isLiked = true
        return
      }
    } catch (err) {
      // 本地查不到, 继续走网络
    }
    // 2. 后端查询 — size=50 覆盖大部分收藏情况, 避免始终查不到 (B3)
    try {
      const token = NetworkService.getToken()
      if (token.length === 0) {
        return
      }
      const resp = await NetworkService.getFavorites(1, 50)
      if (resp.code === 200 && resp.data) {
        const hit = resp.data.records.findIndex((f) => f.id === backendId) >= 0
        this.isLiked = hit
        if (hit) {
          const fav = Favorite.create({
            userId: userId,
            songId: `online_${backendId}`,
            favoriteTime: Date.now()
          })
          await DatabaseService.addFavorite(fav)
        }
      }
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'checkFavoriteStatus 失败: %{public}s', (err as Error).message)
    }
  }

  /**
   * 从 Song.id 提取后端主键 (去掉 "online_" 前缀)
   */
  private extractBackendId(song: Song): number {
    const prefix = 'online_'
    if (song.id.startsWith(prefix)) {
      return parseInt(song.id.substring(prefix.length)) || -1
    }
    // 本地扫描曲目 — 不做收藏
    return -1
  }

  private openComments(): void {
    if (this.currentSong === null) {
      promptAction.showToast({ message: '暂无播放歌曲' })
      return
    }
    const backendId = this.extractBackendId(this.currentSong)
    if (backendId < 0) {
      promptAction.showToast({ message: '本地曲目暂不支持评论' })
      return
    }
    const p: Record<string, number> = { 'targetType': 1, 'targetId': backendId }
    this.pathStack.pushPathByName('CommentPage', p)
  }

  private openSpeedDialog(): void {
    this.speedDialogController.open()
  }

  private onSpeedSelected(speed: number): void {
    AudioService.setSpeed(speed)
    this.playbackSpeed = speed
    promptAction.showToast({ message: '已切换至 ' + this.speedText(speed) + ' 倍速' })
  }

  private speedText(speed: number): string {
    if (speed === 1.0) return '1.0x'
    if (speed === 2.0) return '2.0x'
    return speed.toString() + 'x'
  }

  /**
   * 切换收藏: 乐观UI先翻转, 然后调后端 + 本地DB
   */
  private async toggleFavorite(): Promise<void> {
    if (this.currentSong === null || this.favoriteLoading) {
      return
    }
    const backendId = this.extractBackendId(this.currentSong)
    if (backendId < 0) {
      try {
        promptAction.showToast({ message: '本地曲目暂不支持收藏' })
      } catch (err) {
        // ignore
      }
      return
    }
    const token = NetworkService.getToken()
    if (token.length === 0) {
      try {
        promptAction.showToast({ message: '请先登录' })
      } catch (err) {
        // ignore
      }
      return
    }
    const wasLiked = this.isLiked
    // 乐观UI
    this.isLiked = !wasLiked
    this.favoriteLoading = true
    const userId = AuthService.getUserId()
    try {
      if (wasLiked) {
        await NetworkService.removeFavorite(backendId)
        await DatabaseService.removeFavorite(userId, `online_${backendId}`)
        AppStorage.setOrCreate('favoriteCount', Math.max(0, (AppStorage.get<number>('favoriteCount') ?? 0) - 1))
      } else {
        await NetworkService.addFavorite(backendId)
        const fav = Favorite.create({
          userId: userId,
          songId: `online_${backendId}`,
          favoriteTime: Date.now()
        })
        await DatabaseService.addFavorite(fav)
        AppStorage.setOrCreate('favoriteCount', (AppStorage.get<number>('favoriteCount') ?? 0) + 1)
      }
    } catch (err) {
      // 失败回退
      this.isLiked = wasLiked
      hilog.warn(DOMAIN, TAG, 'toggleFavorite 失败: %{public}s', (err as Error).message)
      try {
        promptAction.showToast({ message: '操作失败' })
      } catch (err2) {
        // ignore
      }
    } finally {
      this.favoriteLoading = false
    }
  }

  private startDiscRotation(): void {
    if (this.rotationTimer !== -1) {
      return
    }
    this.rotationTimer = setInterval(() => {
      this.discRotation = (this.discRotation + 0.6) % 360
    }, 16)
  }

  private stopDiscRotation(): void {
    if (this.rotationTimer !== -1) {
      clearInterval(this.rotationTimer)
      this.rotationTimer = -1
    }
  }

  private async loadLyrics(song: Song): Promise<void> {
    try {
      const content = await LyricsCacheService.getLyrics(song)
      if (content !== null && content.length > 0) {
        this.lyricLines = LyricsParser.parse(content)
        hilog.info(DOMAIN, TAG, 'Lyrics loaded: %{public}d lines', this.lyricLines.length)
      } else {
        this.lyricLines = []
      }
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'loadLyrics 失败: %{public}s', (err as Error).message)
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
    Stack({ alignContent: Alignment.Bottom }) {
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

      PlaylistDrawer({
        visible: this.playlistDrawerVisible,
        onClose: () => { this.playlistDrawerVisible = false }
      })
    }
    .width('100%')
    .height('100%')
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
        .fontWeight(FontWeight.Medium)
        .fontColor('#F0F0F0')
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
    .backgroundColor('#100C0C')
  }

  // ==================== 黑胶唱片 / 歌词 ====================

  @Builder
  buildRecordArea() {
    Stack() {
      Column() {
        Stack({ alignContent: Alignment.Center }) {
          // 辉光层 — 模糊红色圆盘衬托唱片
          Circle({ width: 310, height: 310 })
            .fill(RED_ACCENT)
            .opacity(0.06)
            .blur(24)

          // === 黑胶唱片主体（旋转） ===
          Stack({ alignContent: Alignment.Center }) {
            // 外圈金属边框
            Circle({ width: 290, height: 290 })
              .fill(Color.Transparent)
              .stroke({ width: 2, color: VINYL_RING })

            // 黑色盘面
            Circle({ width: 286, height: 286 })
              .fill(VINYL_PLATE)

            // 密度凹槽纹理 — 增加圈数以模拟真实唱片
            Circle({ width: 272, height: 272 })
              .fill(Color.Transparent)
              .stroke({ width: 0.5, color: VINYL_GROOVE })
            Circle({ width: 256, height: 256 })
              .fill(Color.Transparent)
              .stroke({ width: 0.5, color: VINYL_GROOVE })
            Circle({ width: 241, height: 241 })
              .fill(Color.Transparent)
              .stroke({ width: 0.5, color: VINYL_GROOVE })
            Circle({ width: 225, height: 225 })
              .fill(Color.Transparent)
              .stroke({ width: 0.5, color: VINYL_GROOVE })
            Circle({ width: 210, height: 210 })
              .fill(Color.Transparent)
              .stroke({ width: 0.5, color: VINYL_GROOVE })
            Circle({ width: 195, height: 195 })
              .fill(Color.Transparent)
              .stroke({ width: 0.5, color: VINYL_GROOVE })
            Circle({ width: 180, height: 180 })
              .fill(Color.Transparent)
              .stroke({ width: 0.5, color: VINYL_GROOVE })
            Circle({ width: 166, height: 166 })
              .fill(Color.Transparent)
              .stroke({ width: 0.5, color: VINYL_GROOVE })
            Circle({ width: 155, height: 155 })
              .fill(Color.Transparent)
              .stroke({ width: 0.5, color: VINYL_GROOVE })
            Circle({ width: 146, height: 146 })
              .fill(Color.Transparent)
              .stroke({ width: 0.5, color: VINYL_GROOVE })

            // 下半部红色环境光反射 — 模拟光源照射唱片
            Circle({ width: 286, height: 286 })
              .fill(RED_ACCENT)
              .opacity(0.04)
              .offset({ y: 40 })

            // 中心封面红色光晕
            Circle({ width: 142, height: 142 })
              .fill(RED_ACCENT)
              .opacity(0.12)
              .blur(8)
              .offset({ y: 24 })

            // 中心封面装饰环 — 网易红描边
            Circle({ width: 132, height: 132 })
              .fill(Color.Transparent)
              .stroke({ width: 2, color: RED_ACCENT })
              .opacity(0.7)

            // 中心专辑封面
            CachedImage({
              url: this.coverPath,
              imgWidth: 120,
              imgHeight: 120,
              imgRadius: 60,
              fallbackIcon: $rawfile('icon_cover_placeholder.svg'),
              fallbackColor: VINYL_PLATE
            })
          }
          .width(290)
          .height(290)
          .rotate({ angle: this.discRotation })

          // === 唱臂组件（精制） ===
          // 配重锤
          Circle({ width: 18, height: 18 })
            .fill('#4A4A4A')
            .stroke({ width: 1, color: '#555555' })
            .position({ x: 312, y: 46 })

          // 配重连杆
          Rect()
            .width(10)
            .height(4)
            .radius(2)
            .fill('#666666')
            .position({ x: 296, y: 53 })

          // 底座外圈
          Circle({ width: 22, height: 22 })
            .fill('#5A5A5A')
            .stroke({ width: 1.5, color: '#444444' })
            .position({ x: 283, y: 36 })

          // 底座内芯
          Circle({ width: 10, height: 10 })
            .fill('#3A3A3A')
            .position({ x: 287, y: 40 })

          // 唱臂管 — 粗壮金属杆，从底座向左下延伸
          Rect()
            .width(155)
            .height(5)
            .radius(2.5)
            .fill('#7A7A7A')
            .position({ x: 138, y: 42 })
            .rotate({ angle: 38, centerX: '98%', centerY: '50%' })

          // 唱臂管高光 — 细线模拟金属反光
          Rect()
            .width(150)
            .height(1)
            .radius(0.5)
            .fill('#999999')
            .position({ x: 140, y: 43 })
            .rotate({ angle: 38, centerX: '98%', centerY: '50%' })

          // 唱头壳
          Rect()
            .width(20)
            .height(9)
            .radius(2)
            .fill('#6A6A6A')
            .position({ x: 126, y: 112 })
            .rotate({ angle: 38 })

          // 唱针
          Rect()
            .width(2)
            .height(6)
            .radius(1)
            .fill('#999999')
            .position({ x: 122, y: 119 })
            .rotate({ angle: 38 })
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
    .padding({ top: 48 })
  }

  // ==================== 歌曲信息区 ====================

  @Builder
  buildSongInfo() {
    Column() {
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
          Image($rawfile(this.isLiked ? 'icon_heart_filled.svg' : 'icon_heart_outline.svg'))
            .width(22)
            .height(22)
        }
        .width(28)
        .height(28)
        .backgroundColor(Color.Transparent)
        .onClick(() => {
          this.toggleFavorite()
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
        .onClick(() => { this.openComments() })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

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
          .border({ width: 1, color: '#555555' })
          .onClick(() => {
            promptAction.showToast({ message: '关注功能即将上线' })
          })
      }
      .width('100%')
      .margin({ top: 10 })
    }
    .width('100%')
    .padding({ left: 32, right: 32, top: 28 })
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
    .padding({ left: 32, right: 32, top: 20 })
  }

  // ==================== 主播放控制栏 ====================

  @Builder
  buildMainControls() {
    Column() {
      Row() {
        // 随机播放（弱化）
        Button() {
          Image($rawfile('icon_shuffle.svg'))
            .width(22)
            .height(22)
        }
        .width(28)
        .height(28)
        .backgroundColor(Color.Transparent)

        Blank()

        // 上一曲
        Button() {
          Image($rawfile('icon_previous.svg'))
            .width(26)
            .height(26)
            .fillColor(ICON_MAIN)
        }
        .width(32)
        .height(32)
        .backgroundColor(Color.Transparent)
        .onClick(() => {
          AudioService.playPrevious()
        })

        Blank(16)

        // 播放 / 暂停（核心焦点——红色大圆底）
        Button() {
          if (this.isPlaying) {
            Image($rawfile('icon_pause.svg'))
              .width(30)
              .height(30)
              .fillColor('#FFFFFF')
          } else {
            Image($rawfile('icon_play.svg'))
              .width(30)
              .height(30)
              .fillColor('#FFFFFF')
          }
        }
        .width(56)
        .height(56)
        .borderRadius(28)
        .backgroundColor(RED_ACCENT)
        .shadow({ radius: 16, color: RED_ACCENT, offsetX: 0, offsetY: 0 })
        .onClick(() => {
          const st = AudioService.getState()
          if (st === AudioState.LOADING) return
          if (st === AudioState.PLAYING) {
            AudioService.pause()
          } else {
            AudioService.play()
          }
        })

        Blank(16)

        // 下一曲
        Button() {
          Image($rawfile('icon_next.svg'))
            .width(26)
            .height(26)
            .fillColor(ICON_MAIN)
        }
        .width(32)
        .height(32)
        .backgroundColor(Color.Transparent)
        .onClick(() => {
          AudioService.playNext()
        })

        Blank()

        // 播放列表
        Button() {
          Image($rawfile('icon_playlist.svg'))
            .width(22)
            .height(22)
            .fillColor(ICON_AUX)
        }
        .width(28)
        .height(28)
        .backgroundColor(Color.Transparent)
        .onClick(() => {
          this.playlistDrawerVisible = true
        })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Text('已切换至下一曲')
        .fontSize(12)
        .fontColor(TEXT_SECONDARY)
        .padding({ left: 12, right: 12, top: 6, bottom: 6 })
        .borderRadius(16)
        .backgroundColor(TAG_BG)
        .opacity(0)
        .margin({ top: 12 })
    }
    .width('100%')
    .padding({ left: 32, right: 32, top: 24 })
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
      .onClick(() => { this.openComments() })

      Blank()

      Button() {
        Image($rawfile(this.isLiked ? 'icon_heart_filled.svg' : 'icon_heart_outline.svg'))
          .width(24)
          .height(24)
      }
      .width(36)
      .height(36)
      .backgroundColor(Color.Transparent)
      .onClick(() => {
        this.toggleFavorite()
      })

      Blank()

      Button() {
        Text(this.speedText(this.playbackSpeed))
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.playbackSpeed === 1.0 ? ICON_MAIN : '#C4A88C')
      }
      .width(44)
      .height(36)
      .backgroundColor(Color.Transparent)
      .onClick(() => { this.openSpeedDialog() })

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
    .padding({ left: 40, right: 40, top: 28 })
  }
}

/**
 * PlaylistPage — 歌单详情页（通用模板）
 *
 * 导航栏 → 大封面歌单头部 → 播放操作栏 → 歌曲列表 → MiniPlayerBar
 * playlistId=0 → 每日推荐，id>0 → 指定歌单
 */
import { PlaylistSongItem } from '../components/PlaylistSongItem'
import { MiniPlayerBar } from '../components/MiniPlayerBar'
import { CachedImage } from '../components/CachedImage'
import { NetworkService } from '../service/NetworkService'
import { AudioService } from '../service/AudioService'
import { AppConfig } from '../common/AppConfig'
import { Song } from '../model/Song'
import { promptAction } from '@kit.ArkUI'
import { hilog } from '@kit.PerformanceAnalysisKit'

const DOMAIN = 0x000B
const TAG = 'PlaylistPage'

interface ApiSong {
  id: number
  songId: string
  title: string
  artist: string
  album: string
  duration: number
  coverUrl: string
  filePath: string
}

interface PlaylistDetail {
  id: number
  name: string
  coverUrl: string
  description: string
  songs: ApiSong[]
}

@Component
export struct PlaylistPage {
  pathStack: NavPathStack = new NavPathStack()
  playlistId: number = 0

  @State playlistName: string = ''
  @State playlistDesc: string = ''
  @State playlistCoverUrl: string = ''
  @State songs: ApiSong[] = []
  @State loading: boolean = true

  private readonly coverColors: string[] = [
    '#4A90D9', '#E67E22', '#7B68EE', '#2ECC71', '#E74C3C',
    '#3498DB', '#9B59B6', '#1ABC9C', '#F39C12', '#D4885A'
  ]

  aboutToAppear(): void {
    this.loadPlaylist()
  }

  private async loadPlaylist(): Promise<void> {
    this.loading = true
    try {
      const path = this.playlistId === 0
        ? '/api/public/playlists/daily'
        : `/api/public/playlists/${this.playlistId}`

      const response = await NetworkService.get<PlaylistDetail>(path)
      if (response && response.code === 200 && response.data) {
        this.playlistName = response.data.name || '未知歌单'
        this.playlistDesc = response.data.description || ''
        this.playlistCoverUrl = response.data.coverUrl || ''
        this.songs = response.data.songs || []
      } else {
        promptAction.showToast({ message: '加载歌单失败' })
      }
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'Load playlist failed: %{public}s', (err as Error).message)
      promptAction.showToast({ message: '网络错误' })
    } finally {
      this.loading = false
    }
  }

  private getCoverColor(index: number): string {
    return this.coverColors[index % this.coverColors.length]
  }

  private getTotalDuration(): string {
    let totalSec = 0
    for (const s of this.songs) {
      totalSec += s.duration || 0
    }
    if (totalSec === 0) return `${this.songs.length}首`
    const hours = Math.floor(totalSec / 3600)
    const minutes = Math.floor((totalSec % 3600) / 60)
    if (hours > 0) {
      return `${this.songs.length}首 · ${hours}小时${minutes}分钟`
    }
    return `${this.songs.length}首 · ${minutes}分钟`
  }

  private playAll(): void {
    if (this.songs.length === 0) {
      promptAction.showToast({ message: '歌单为空' })
      return
    }
    this.playSong(0)
  }

  private playSong(index: number): void {
    if (this.songs.length === 0) {
      return
    }
    const songList: Song[] = this.songs.map((apiSong: ApiSong) => {
      const streamUrl = `${AppConfig.apiBaseUrl}/api/songs/${apiSong.id}/stream.mp3`
      return Song.create({
        id: `online_${apiSong.id}`,
        title: apiSong.title,
        artist: apiSong.artist || '未知',
        album: apiSong.album || '',
        duration: (apiSong.duration || 0) * 1000,
        filePath: streamUrl,
        coverUrl: `${AppConfig.apiBaseUrl}/api/songs/${apiSong.id}/cover`,
        source: 1,
        scanTime: Date.now()
      })
    })
    AudioService.setPlaylist(songList, index)
  }

  build() {
    Column() {
      // ===== 顶部导航栏 =====
      Row() {
        Image($rawfile('icon_arrow_left.svg'))
          .width(22).height(22).fillColor('#FFFFFF')
          .onClick(() => { this.pathStack.pop() })

        Blank()

        Row() {
          Image($rawfile('icon_search.svg'))
            .width(20).height(20).fillColor('#FFFFFF').margin({ right: 16 })
          Row() {
            Column().width(2.5).height(2.5).borderRadius(1.25).backgroundColor('#FFFFFF')
            Column().width(2.5).height(2.5).borderRadius(1.25).backgroundColor('#FFFFFF').margin({ left: 4 })
            Column().width(2.5).height(2.5).borderRadius(1.25).backgroundColor('#FFFFFF').margin({ left: 4 })
          }
        }
      }
      .width('100%')
      .height(46)
      .padding({ left: 16, right: 16, top: 10 })
      .alignItems(VerticalAlign.Center)

      if (this.loading) {
        Column() {
          Text('加载中...')
            .fontSize(14).fontColor('#666666')
        }
        .width('100%').layoutWeight(1)
        .justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
      } else {
        Scroll() {
          Column() {
            // ===== 歌单头部信息区（紧凑）=====
            Column() {
              // 大封面 — 优先网络封面, 否则深灰微渐变 + 细线性音符
              if (this.playlistCoverUrl.length > 0) {
                CachedImage({
                  url: this.playlistCoverUrl,
                  imgWidth: '55%',
                  imgHeight: '55%',
                  imgRadius: 12,
                  fallbackColor: '#2A2A2A'
                })
                  .aspectRatio(1)
                  .margin({ bottom: 20 })
              } else {
                Column() {
                  Image($rawfile('icon_cover_placeholder.svg'))
                    .width(32).height(32).fillColor('#888888')
                }
                .width('55%')
                .aspectRatio(1)
                .borderRadius(12)
                .linearGradient({ angle: 135, colors: [['#2A2A2A', 0.0], ['#1A1A1A', 1.0]] })
                .justifyContent(FlexAlign.Center)
                .alignItems(HorizontalAlign.Center)
                .margin({ bottom: 20 })
              }

              // 标题 — 26fp 字重600
              Text(this.playlistName)
                .fontSize(26)
                .fontWeight(FontWeight.Medium)
                .fontColor('#FFFFFF')
                .margin({ bottom: 8 })

              // 副标题 — 14fp 浅灰
              Text('每日更新')
                .fontSize(14)
                .fontWeight(FontWeight.Normal)
                .fontColor('#888888')
                .margin({ bottom: 12 })

              // 描述 — 12fp 更弱 + 14vp 箭头
              Row() {
                Text(this.playlistDesc.length > 0 ? this.playlistDesc : '反复聆听你最爱的歌，红心越多，推荐越准~')
                  .fontSize(12)
                  .fontColor('#666666')
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })

                Image($rawfile('icon_search.svg'))
                  .width(14).height(14).fillColor('#888888')
                  .margin({ left: 4 })
              }
              .margin({ bottom: 16 })

              // 3 个胶囊按钮 — 36vp 高，8vp 圆角
              Row() {
                this.buildPillButton('icon_share.svg', '105万')
                this.buildPillButton('icon_comment.svg', '117万')
                this.buildPillButton('icon_heart.svg', '3744万')
              }
              .width('100%')
              .justifyContent(FlexAlign.SpaceEvenly)
              .padding({ left: 16, right: 16 })
            }
            .width('100%')
            .alignItems(HorizontalAlign.Center)
            .padding({ top: 4, bottom: 12 })

            // ===== 播放操作栏 — 52vp 轻薄 =====
            Row() {
              Button() {
                Image($rawfile('icon_play.svg'))
                  .width(16).height(16).fillColor('#FFFFFF')
              }
              .width(44).height(44).borderRadius(22)
              .backgroundColor('#EC4141')
              .margin({ right: 12 })
              .onClick(() => { this.playAll() })

              Column() {
                Text('播放全部')
                  .fontSize(16).fontWeight(FontWeight.Medium).fontColor('#FFFFFF')
                  .margin({ bottom: 2 })
                Text(this.getTotalDuration())
                  .fontSize(12).fontColor('#888888')
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)

              Image($rawfile('icon_download_bar.svg'))
                .width(20).height(20).fillColor('#FFFFFF').margin({ right: 14 })
              Image($rawfile('icon_sort.svg'))
                .width(20).height(20).fillColor('#FFFFFF')
            }
            .width('100%')
            .height(52)
            .padding({ left: 16, right: 16 })
            .alignItems(VerticalAlign.Center)

            // 0.5vp 极细分割线
            Divider().color('#333333').strokeWidth(0.5).margin({ left: 16, right: 16 })

            // ===== 歌曲列表 — 60vp 行高，无分割线 =====
            ForEach(this.songs, (song: ApiSong, index: number) => {
              PlaylistSongItem({
                index: index + 1,
                title: song.title,
                artist: song.artist || '未知',
                album: song.album || '',
                coverUrl: song.coverUrl || '',
                coverColor: this.getCoverColor(index),
                onPlay: () => { this.playSong(index) }
              })
            })

            Blank(68)
          }
        }
        .scrollable(ScrollDirection.Vertical)
        .scrollBar(BarState.Off)
        .layoutWeight(1)
        .width('100%')
      }

      // ===== 底部悬浮 MiniPlayerBar =====
      MiniPlayerBar({
        onBarClick: () => {
          this.pathStack.pushPathByName('PlayerPage', '')
        }
      })
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#121212')
  }

  @Builder
  buildPillButton(icon: string, count: string) {
    Row() {
      Image($rawfile(icon))
        .width(18).height(18).fillColor('#FFFFFF').margin({ right: 6 })
      Text(count)
        .fontSize(13).fontColor('#FFFFFF')
    }
    .height(36)
    .padding({ left: 12, right: 12 })
    .borderRadius(8)
    .backgroundColor('#1E1E1E')
    .opacity(0.9)
    .alignItems(VerticalAlign.Center)
  }
}

/**
 * PlaylistPage — 歌单详情页（通用模板）
 *
 * 导航栏 → 大封面歌单头部 → 播放操作栏 → 歌曲列表 → MiniPlayerBar
 * playlistId=0 → 每日推荐，id>0 → 指定歌单
 */
import { PlaylistSongItem } from '../components/PlaylistSongItem'
import { MiniPlayerBar } from '../components/MiniPlayerBar'
import { SongCollectionHeader } from '../components/SongCollectionHeader'
import { PlaylistDrawer } from '../components/PlaylistDrawer'
import { SongActionSheet, SongActionInfo } from '../components/SongActionSheet'
import { DownloadService } from '../service/DownloadService'
import { NetworkService, PlaylistSongData, PlaylistDetailData } from '../service/NetworkService'
import { AudioService } from '../service/AudioService'
import { AppConfig } from '../common/AppConfig'
import { Song } from '../model/Song'
import { promptAction } from '@kit.ArkUI'
import { hilog } from '@kit.PerformanceAnalysisKit'

const DOMAIN = 0x000B
const TAG = 'PlaylistPage'

@Component
export struct PlaylistPage {
  pathStack: NavPathStack = new NavPathStack()
  playlistId: number = 0
  @State playlistName: string = ''
  @State playlistDesc: string = ''
  @State playlistCoverUrl: string = ''
  @State songs: PlaylistSongData[] = []
  @State loading: boolean = true
  @State playlistPlayCount: number = 0
  @State playlistSongCount: number = 0
  @State playlistDrawerVisible: boolean = false
  @State isFavorited: boolean = false
  @State favoriteCollecting: boolean = false
  @State commentCount: number = 0
  @State songActionSheetVisible: boolean = false
  @State selectedSong: SongActionInfo = {
    backendId: 0, title: '', artist: '', coverUrl: '', isFavorited: false, songId: ''
  }
  private readonly coverColors: string[] = [
    '#4A90D9', '#E67E22', '#7B68EE', '#2ECC71', '#E74C3C',
    '#3498DB', '#9B59B6', '#1ABC9C', '#F39C12', '#D4885A'
  ]

  aboutToAppear(): void {
    this.loadPlaylist()
    this.loadCommentCount()
  }

  private async loadCommentCount(): Promise<void> {
    if (this.playlistId <= 0) { return }
    try {
      const resp = await NetworkService.getComments(0, this.playlistId, 1, 1)
      if (resp && resp.code === 200 && resp.data) {
        this.commentCount = resp.data.total
      }
    } catch (e) {
      hilog.warn(DOMAIN, TAG, 'loadCommentCount failed')
    }
  }

  private openComments(): void {
    if (this.playlistId <= 0) {
      promptAction.showToast({ message: '该歌单暂不支持评论' })
      return
    }
    const p: Record<string, number> = { 'targetType': 0, 'targetId': this.playlistId }
    this.pathStack.pushPathByName('CommentPage', p)
  }

  private async loadPlaylist(): Promise<void> {
    this.loading = true
    try {
      const response = await NetworkService.getPlaylistDetail(this.playlistId)
      if (response && response.code === 200 && response.data) {
        this.playlistName = response.data.name || '未知歌单'
        this.playlistDesc = response.data.description || ''
        this.playlistCoverUrl = response.data.coverUrl || ''
        this.songs = response.data.songs || []
        this.playlistSongCount = (response.data.songs || []).length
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

  private async toggleFavorite(): Promise<void> {
    if (this.favoriteCollecting) return
    this.favoriteCollecting = true
    try {
      if (this.isFavorited) {
        const resp = await NetworkService.unfavoritePlaylist(this.playlistId)
        if (resp && resp.code === 200) {
          this.isFavorited = false
          const trigger = (AppStorage.get<number>('refreshFavoritesTrigger') ?? 0) + 1
          AppStorage.setOrCreate('refreshFavoritesTrigger', trigger)
          promptAction.showToast({ message: '已取消收藏' })
        }
      } else {
        const resp = await NetworkService.favoritePlaylist(this.playlistId)
        if (resp && resp.code === 200) {
          this.isFavorited = true
          const trigger = (AppStorage.get<number>('refreshFavoritesTrigger') ?? 0) + 1
          AppStorage.setOrCreate('refreshFavoritesTrigger', trigger)
          promptAction.showToast({ message: '已收藏歌单' })
        }
      }
    } catch (e) {
      promptAction.showToast({ message: '操作失败' })
    } finally {
      this.favoriteCollecting = false
    }
  }

  private playSong(index: number): void {
    if (this.songs.length === 0) {
      return
    }
    this.playlistPlayCount++
    const songList: Song[] = this.songs.map((apiSong: PlaylistSongData) => {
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
    Stack({ alignContent: Alignment.Top }) {
      // ===== 前景内容（可滚动）=====
      Column() {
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
              // 导航栏占位 — 避免内容被固定导航栏遮挡
              Blank(46)

              // ===== 通用歌单头部模板 =====
              SongCollectionHeader({
                coverUrl: this.playlistCoverUrl,
                title: this.playlistName,
                subtitle: '每日更新',
                description: this.playlistDesc.length > 0 ? this.playlistDesc : '反复聆听你最爱的歌，红心越多，推荐越准~',
                pill1Icon: $rawfile('icon_share.svg'),
                pill1Text: `${this.playlistSongCount}首`,
                pill2Icon: $rawfile('icon_comment.svg'),
                pill2Text: `${this.commentCount}评论`,
                pill3Icon: $rawfile('icon_heart_outline.svg'),
                pill3Text: this.isFavorited ? '已收藏' : '收藏',
                isPill3Active: this.isFavorited,
                playBarSubtitle: this.getTotalDuration(),
                onPlayAll: () => { this.playAll() },
                onPill3Click: () => { this.toggleFavorite() },
                onPill2Click: () => { this.openComments() }
              })

              // ===== 歌曲列表 =====
              ForEach(this.songs, (song: PlaylistSongData, index: number) => {
                PlaylistSongItem({
                  index: index + 1,
                  title: song.title,
                  artist: song.artist || '未知',
                  album: song.album || '',
                  coverUrl: song.coverUrl || '',
                  coverColor: this.getCoverColor(index),
                  onPlay: () => {
                    this.playSong(index)
                  },
                  onMoreClick: () => {
                    this.selectedSong = {
                      backendId: song.id,
                      title: song.title,
                      artist: song.artist || '未知',
                      coverUrl: song.coverUrl || '',
                      isFavorited: false,
                      songId: `online_${song.id}`
                    }
                    this.songActionSheetVisible = true
                  }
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
          },
          onOpenPlaylist: () => {
            this.playlistDrawerVisible = true
          }
        })
      }
      .width('100%')
      .height('100%')

      // ===== 固定顶部导航栏（透明底，浮于滚动内容之上）=====
      Row() {
        Image($rawfile('icon_arrow_left.svg'))
          .width(22).height(22).fillColor('#FFFFFF')
          .onClick(() => {
            this.pathStack.pop()
          })

        Blank()

        Row() {
          Image($rawfile('icon_search.svg'))
            .width(20).height(20).fillColor('#FFFFFF').margin({ right: 16 })
          Row() {
            Column().width(2.5).height(2.5).borderRadius(1.25).backgroundColor('#FFFFFF')
            Column()
              .width(2.5)
              .height(2.5)
              .borderRadius(1.25)
              .backgroundColor('#FFFFFF')
              .margin({ left: 4 })
            Column()
              .width(2.5)
              .height(2.5)
              .borderRadius(1.25)
              .backgroundColor('#FFFFFF')
              .margin({ left: 4 })
          }
        }
      }
      .width('100%')
      .height(46)
      .padding({ left: 16, right: 16, top: 10 })
      .alignItems(VerticalAlign.Center)
      .backgroundColor(Color.Transparent)

      PlaylistDrawer({
        visible: this.playlistDrawerVisible,
        onClose: () => { this.playlistDrawerVisible = false }
      })

      SongActionSheet({
        visible: this.songActionSheetVisible,
        songInfo: this.selectedSong,
        onClose: () => { this.songActionSheetVisible = false },
        onDownload: (backendId: number, songId: string, title: string, artist: string, coverUrl: string) => {
          DownloadService.startDownload(backendId, songId, title, artist, coverUrl)
          promptAction.showToast({ message: '开始下载' })
        },
        onToggleFavorite: (backendId: number) => {
          promptAction.showToast({ message: '收藏功能请在收藏页操作' })
        }
      })
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#121212')
  }
}
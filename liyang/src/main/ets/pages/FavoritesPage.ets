/**
 * FavoritesPage — 我的收藏（复用歌单模板）
 *
 * 布局: 浮动导航栏 → 模糊封面头部 → 播放全部栏 → 歌曲列表 → MiniPlayerBar
 */
import { PlaylistSongItem } from '../components/PlaylistSongItem'
import { MiniPlayerBar } from '../components/MiniPlayerBar'
import { SongCollectionHeader } from '../components/SongCollectionHeader'
import { PlaylistDrawer } from '../components/PlaylistDrawer'
import { SongActionSheet, SongActionInfo } from '../components/SongActionSheet'
import { DownloadService } from '../service/DownloadService'
import { NetworkService, FavoriteSongData } from '../service/NetworkService'
import { AudioService } from '../service/AudioService'
import { AppConfig } from '../common/AppConfig'
import { Song } from '../model/Song'
import { promptAction } from '@kit.ArkUI'
import { hilog } from '@kit.PerformanceAnalysisKit'

const DOMAIN = 0x0011
const TAG = 'FavoritesPage'

const COVER_COLORS: string[] = [
  '#EC4141', '#4A90D9', '#E67E22', '#7B68EE', '#2ECC71',
  '#E74C3C', '#3498DB', '#9B59B6', '#1ABC9C', '#F39C12'
]

@Component
export struct FavoritesPage {
  pathStack: NavPathStack = new NavPathStack()
  @State songs: FavoriteSongData[] = []
  @State loading: boolean = true
  @State page: number = 1
  @State hasMore: boolean = false
  @State playlistCoverUrl: string = ''
  @State totalCount: number = 0
  @StorageLink('favoritePlayCount') playCount: number = 0
  @State playlistDrawerVisible: boolean = false
  @State songActionSheetVisible: boolean = false
  @State selectedSong: SongActionInfo = {
    backendId: 0, title: '', artist: '', coverUrl: '', isFavorited: false, songId: ''
  }

  aboutToAppear(): void {
    this.loadPage(1)
  }

  private async loadPage(p: number): Promise<void> {
    this.loading = true
    try {
      const resp = await NetworkService.getFavorites(p, 30)
      if (resp.code === 200 && resp.data) {
        this.totalCount = resp.data.total
        if (p === 1) {
          this.songs = resp.data.records
          if (this.songs.length > 0) {
            const first = this.songs[0]
            this.playlistCoverUrl = first.coverUrl || `${AppConfig.apiBaseUrl}/api/songs/${first.id}/cover`
          }
        } else {
          this.songs = this.songs.concat(resp.data.records)
        }
        this.page = p
        this.hasMore = resp.data.current < resp.data.pages
      }
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'Load failed: %{public}s', (err as Error).message)
      promptAction.showToast({ message: '加载失败' })
    } finally {
      this.loading = false
    }
  }

  private getCoverColor(index: number): string {
    return COVER_COLORS[index % COVER_COLORS.length]
  }

  private getTotalText(): string {
    if (this.totalCount === 0) return ''
    return `${this.totalCount}首`
  }

  private playAll(): void {
    if (this.songs.length === 0) {
      promptAction.showToast({ message: '暂无收藏' })
      return
    }
    this.playSong(0)
  }

  private playSong(index: number): void {
    if (this.songs.length === 0) return
    this.playCount++
    const songList: Song[] = this.songs.map((s: FavoriteSongData) => {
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
    AudioService.setPlaylist(songList, index)
  }

  private async removeFavorite(index: number): Promise<void> {
    const song = this.songs[index]
    if (song === undefined || song === null) return
    try {
      const resp = await NetworkService.removeFavorite(song.id)
      if (resp.code !== 200) throw new Error('removeFavorite failed')
      const updated: FavoriteSongData[] = this.songs
      updated.splice(index, 1)
      this.songs = updated
      this.totalCount--
      AppStorage.setOrCreate('favoriteCount', Math.max(0, (AppStorage.get<number>('favoriteCount') ?? 0) - 1))
      hilog.info(DOMAIN, TAG, '取消收藏成功, songId=%{public}d', song.id)
    } catch (err) {
      hilog.warn(DOMAIN, TAG, '取消收藏失败: %{public}s', (err as Error).message)
      promptAction.showToast({ message: '操作失败' })
    }
  }

  build() {
    Stack({ alignContent: Alignment.Top }) {
      Column() {
        if (this.loading && this.songs.length === 0) {
          Column() {
            Text('加载中...')
              .fontSize(14).fontColor('#666666')
          }
          .width('100%').layoutWeight(1)
          .justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
        } else if (this.songs.length === 0 && !this.loading) {
          Column() {
            Image($rawfile('icon_heart_outline.svg'))
              .width(48).height(48).fillColor('#666666').margin({ bottom: 12 })
            Text('暂无收藏')
              .fontSize(15).fontColor('#666666').margin({ bottom: 4 })
            Text('去探索喜欢的音乐吧')
              .fontSize(13).fontColor('#555555')
          }
          .width('100%').layoutWeight(1)
          .justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
        } else {
          Scroll() {
            Column() {
              Blank(46)

              // ===== 通用歌单头部模板 =====
              SongCollectionHeader({
                coverUrl: this.playlistCoverUrl,
                title: '我喜欢的音乐',
                subtitle: '收藏的歌单',
                description: this.totalCount > 0 ? `共 ${this.totalCount} 首 · 红心越多推荐越准` : '红心越多，推荐越准',
                coverFallbackIcon: $rawfile('icon_heart_outline.svg'),
                coverFallbackBg: '#EC4141',
                pill1Icon: $rawfile('icon_share.svg'),
                pill1Text: `${this.totalCount}首`,
                pill2Icon: $rawfile('icon_comment.svg'),
                pill2Text: `${this.playCount}次播放`,
                pill3Icon: $rawfile('icon_heart.svg'),
                pill3Text: '收藏',
                playBarSubtitle: this.getTotalText(),
                onPlayAll: () => { this.playAll() }
              })

              // ===== 歌曲列表 =====
              ForEach(this.songs, (song: FavoriteSongData, index: number) => {
                PlaylistSongItem({
                  index: index + 1,
                  title: song.title,
                  artist: song.artist || '未知',
                  album: song.album || '',
                  coverUrl: song.coverUrl || `${AppConfig.apiBaseUrl}/api/songs/${song.id}/cover`,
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
                      isFavorited: true,
                      songId: `online_${song.id}`
                    }
                    this.songActionSheetVisible = true
                  }
                })
                  .gesture(
                    LongPressGesture({ repeat: false })
                      .onAction(() => {
                        this.removeFavorite(index)
                      })
                  )
              }, (song: FavoriteSongData, index: number) => `${song.id}-${index}`)

              if (this.hasMore) {
                Row() {
                  Text('加载更多')
                    .fontSize(14).fontColor('#999999')
                }
                .width('100%').height(44)
                .justifyContent(FlexAlign.Center)
                .onClick(() => {
                  this.loadPage(this.page + 1)
                })
              }

              Blank(68)
            }
          }
          .scrollable(ScrollDirection.Vertical)
          .scrollBar(BarState.Off)
          .layoutWeight(1)
          .width('100%')
        }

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

      // ===== 固定顶部导航栏 =====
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
          this.removeFavorite(this.songs.findIndex((s: FavoriteSongData) => s.id === backendId))
        }
      })
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#121212')
  }
}
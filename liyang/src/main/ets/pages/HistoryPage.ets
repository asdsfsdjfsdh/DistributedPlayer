/**
 * HistoryPage — 最近播放（复用歌单模板）
 *
 * 布局: 浮动导航栏 → 模糊封面头部 → 播放全部栏 → 歌曲列表 → MiniPlayerBar
 */
import { PlaylistSongItem } from '../components/PlaylistSongItem'
import { MiniPlayerBar } from '../components/MiniPlayerBar'
import { SongCollectionHeader } from '../components/SongCollectionHeader'
import { PlaylistDrawer } from '../components/PlaylistDrawer'
import { SongActionSheet, SongActionInfo } from '../components/SongActionSheet'
import { DownloadService } from '../service/DownloadService'
import { NetworkService, HistoryRecordData } from '../service/NetworkService'
import { AudioService } from '../service/AudioService'
import { AppConfig } from '../common/AppConfig'
import { Song } from '../model/Song'
import { promptAction } from '@kit.ArkUI'
import { hilog } from '@kit.PerformanceAnalysisKit'

const DOMAIN = 0x0012
const TAG = 'HistoryPage'

const COVER_COLORS: string[] = [
  '#4A90D9', '#E67E22', '#7B68EE', '#2ECC71', '#E74C3C',
  '#3498DB', '#9B59B6', '#1ABC9C', '#F39C12', '#EC4141'
]

@Component
export struct HistoryPage {
  pathStack: NavPathStack = new NavPathStack()
  @State records: HistoryRecordData[] = []
  @State loading: boolean = true
  @State page: number = 1
  @State hasMore: boolean = false
  @State playlistCoverUrl: string = ''
  @State totalCount: number = 0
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
      const resp = await NetworkService.getHistory(p, 30)
      if (resp.code === 200 && resp.data) {
        this.totalCount = resp.data.total
        if (p === 1) {
          this.records = resp.data.records
          if (this.records.length > 0) {
            const first = this.records[0]
            this.playlistCoverUrl = first.song.coverUrl
              || `${AppConfig.apiBaseUrl}/api/songs/${first.song.id}/cover`
          }
        } else {
          this.records = this.records.concat(resp.data.records)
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
    if (this.records.length === 0) {
      promptAction.showToast({ message: '暂无播放记录' })
      return
    }
    this.playSong(0)
  }

  private playSong(index: number): void {
    if (this.records.length === 0) return
    const songList: Song[] = this.records.map((r: HistoryRecordData) => {
      const s = r.song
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

  build() {
    Stack({ alignContent: Alignment.Top }) {
      Column() {
        if (this.loading && this.records.length === 0) {
          Column() {
            Text('加载中...')
              .fontSize(14).fontColor('#666666')
          }
          .width('100%').layoutWeight(1)
          .justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
        } else if (this.records.length === 0 && !this.loading) {
          Column() {
            Image($rawfile('icon_clock.svg'))
              .width(48).height(48).fillColor('#666666').margin({ bottom: 12 })
            Text('暂无播放记录')
              .fontSize(15).fontColor('#666666').margin({ bottom: 4 })
            Text('去发现更多好音乐吧')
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
                title: '最近播放',
                subtitle: '播放历史',
                description: this.totalCount > 0 ? `共 ${this.totalCount} 首记录` : '听过的都在这里',
                coverFallbackIcon: $rawfile('icon_clock.svg'),
                coverFallbackBg: '#4A90D9',
                pill1Icon: $rawfile('icon_share.svg'),
                pill1Text: `${this.totalCount}首`,
                pill2Icon: $rawfile('icon_comment.svg'),
                pill2Text: '历史',
                pill3Icon: $rawfile('icon_clock.svg'),
                pill3Text: '最近',
                playBarSubtitle: this.getTotalText(),
                onPlayAll: () => { this.playAll() }
              })

              // ===== 歌曲列表 =====
              ForEach(this.records, (rec: HistoryRecordData, index: number) => {
                PlaylistSongItem({
                  index: index + 1,
                  title: rec.song.title,
                  artist: rec.song.artist || '未知',
                  album: rec.song.album || '',
                  coverUrl: rec.song.coverUrl || `${AppConfig.apiBaseUrl}/api/songs/${rec.song.id}/cover`,
                  coverColor: this.getCoverColor(index),
                  onPlay: () => {
                    this.playSong(index)
                  },
                  onMoreClick: () => {
                    this.selectedSong = {
                      backendId: rec.song.id,
                      title: rec.song.title,
                      artist: rec.song.artist || '未知',
                      coverUrl: rec.song.coverUrl || '',
                      isFavorited: false,
                      songId: `online_${rec.song.id}`
                    }
                    this.songActionSheetVisible = true
                  }
                })
              }, (rec: HistoryRecordData, index: number) => `${rec.id}-${index}`)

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
          promptAction.showToast({ message: '收藏功能请在收藏页操作' })
        }
      })
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#121212')
  }
}

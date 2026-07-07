/**
 * FavoritesPage — 我的收藏页面
 *
 * 布局: 顶部 NavBar(返回 + 标题) → 歌曲列表(分页) → MiniPlayerBar
 * - 列表行复用 PlaylistSongItem, 支持取消收藏(长按弹出确认)
 * - 点击行播放歌曲, 自动加载完整播放列表
 */
import { PlaylistSongItem } from '../components/PlaylistSongItem'
import { MiniPlayerBar } from '../components/MiniPlayerBar'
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

  aboutToAppear(): void {
    this.loadPage(1)
  }

  /**
   * 分页加载收藏列表
   */
  private async loadPage(p: number): Promise<void> {
    this.loading = true
    try {
      const resp = await NetworkService.getFavorites(p, 30)
      if (resp.code === 200 && resp.data) {
        if (p === 1) {
          this.songs = resp.data.records
        } else {
          // 追加分页
          const existing: FavoriteSongData[] = this.songs
          this.songs = existing.concat(resp.data.records)
        }
        this.page = p
        this.hasMore = resp.data.current < resp.data.pages
        hilog.info(DOMAIN, TAG, '收藏列表加载成功, 当前 %{public}d 首, 共 %{public}d 页',
          this.songs.length, resp.data.pages)
      }
    } catch (err) {
      hilog.error(DOMAIN, TAG, '收藏列表加载失败: %{public}s', (err as Error).message)
      try {
        promptAction.showToast({ message: '加载失败' })
      } catch (err2) {
        // ignore
      }
    } finally {
      this.loading = false
    }
  }

  /**
   * 点击行 → 加载完整播放列表并跳转播放页
   */
  private playSong(index: number): void {
    if (this.songs.length === 0) {
      return
    }
    const songList: Song[] = this.songs.map((s: FavoriteSongData) => {
      const streamUrl = `${AppConfig.apiBaseUrl}/api/songs/${s.id}/stream.mp3`
      const coverUrl = `${AppConfig.apiBaseUrl}/api/songs/${s.id}/cover`
      return Song.create({
        id: `online_${s.id}`,
        title: s.title,
        artist: s.artist || '�未知',
        album: s.album || '',
        duration: (s.duration || 0) * 1000,
        filePath: streamUrl,
        coverUrl: coverUrl,
        source: 1,
        scanTime: Date.now()
      })
    })
    AudioService.setPlaylist(songList, index)
    this.pathStack.pushPathByName('PlayerPage', '')
  }

  /**
   * 取消收藏 — 弹确认窗, 调后端 API, 成功后从列表移除
   */
  private async removeFavorite(index: number): Promise<void> {
    const song = this.songs[index]
    if (song === undefined || song === null) {
      return
    }
    try {
      const resp = await NetworkService.removeFavorite(song.id)
      if (resp.code !== 200) {
        throw new Error('removeFavorite failed')
      }
      // 从列表中移除
      const updated: FavoriteSongData[] = this.songs
      updated.splice(index, 1)
      this.songs = updated
      hilog.info(DOMAIN, TAG, '取消收藏成功, songId=%{public}d', song.id)
    } catch (err) {
      hilog.warn(DOMAIN, TAG, '取消收藏失败: %{public}s', (err as Error).message)
      try {
        promptAction.showToast({ message: '操作失败' })
      } catch (err2) {
        // ignore
      }
    }
  }

  private getCoverColor(index: number): string {
    return COVER_COLORS[index % COVER_COLORS.length]
  }

  build() {
    Column() {
      // === 导航栏 ===
      Row() {
        Button() {
          Image($rawfile('icon_arrow_left.svg'))
            .width(20).height(20).fillColor('#FFFFFF')
        }
        .width(36).height(36).backgroundColor(Color.Transparent)
        .onClick(() => { this.pathStack.pop() })

        Text('我的收藏')
          .fontSize(18).fontWeight(FontWeight.Medium).fontColor('#FFFFFF')
          .layoutWeight(1).textAlign(TextAlign.Center)
          .margin({ left: -36 })

        Text(this.songs.length + '�首')
          .fontSize(13).fontColor('#999999')
      }
      .width('100%').height(48)
      .padding({ left: 12, right: 16 })
      .alignItems(VerticalAlign.Center)
      .backgroundColor('#121212')

      Divider().color('#333333').strokeWidth(0.5)

      // === 歌曲列表 ===
      if (this.loading && this.songs.length === 0) {
        Column() {
          Text('加载中...')
            .fontSize(14).fontColor('#666666')
        }
        .width('100%').layoutWeight(1)
        .justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
      } else if (this.songs.length === 0) {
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
        List() {
          ForEach(this.songs, (song: FavoriteSongData, index: number) => {
            ListItem() {
              PlaylistSongItem({
                index: index + 1,
                title: song.title,
                artist: song.artist || '未知',
                album: song.album || '',
                coverUrl: `${AppConfig.apiBaseUrl}/api/songs/${song.id}/cover`,
                coverColor: this.getCoverColor(index),
                onPlay: () => { this.playSong(index) }
              })
                .gesture(
                  LongPressGesture({ repeat: false })
                    .onAction(() => { this.removeFavorite(index) })
                )
            }
          }, (song: FavoriteSongData, index: number) => `${song.id}-${index}`)

          if (this.hasMore) {
            ListItem() {
              Row() {
                Text('加载更多')
                  .fontSize(14).fontColor('#999999')
              }
              .width('100%').height(44)
              .justifyContent(FlexAlign.Center)
              .onClick(() => { this.loadPage(this.page + 1) })
            }
          }

          ListItem() {
            Row() {
              Blank()
            }
            .width('100%').height(68)
          }
}
    .scrollBar(BarState.Off)
    .layoutWeight(1)
    .width('100%')
      }

      Divider().color('#333333').strokeWidth(0.5)

      MiniPlayerBar({
        onBarClick: () => { this.pathStack.pushPathByName('PlayerPage', '') }
      })
    }
    .width('100%').height('100%')
    .backgroundColor('#121212')
  }
}
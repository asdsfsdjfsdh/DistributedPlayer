/**
 * LocalMusicPage — 本地音乐页面
 *
 * 统一展示：文件扫描到的本地歌曲 + 用户下载的歌曲
 * 从 DB song 表加载 source=0(扫描) + source=2(下载)，也合并 DownloadService 中的下载中任务
 */
import { Song } from '../model/Song'
import { DownloadService } from '../service/DownloadService'
import { DatabaseService } from '../service/DatabaseService'
import { FileScanService } from '../service/FileScanService'
import { AudioService } from '../service/AudioService'
import { DownloadTask, DownloadStatus } from '../model/DownloadTask'
import { promptAction } from '@kit.ArkUI'

const DOMAIN = 0x0016
const TAG = 'LocalMusicPage'

const COVER_COLORS: string[] = [
  '#4A90D9', '#E67E22', '#7B68EE', '#2ECC71', '#E74C3C',
  '#3498DB', '#9B59B6', '#1ABC9C', '#F39C12', '#D4885A'
]

interface LocalSongItem {
  id: string
  title: string
  artist: string
  filePath: string
  coverUrl: string
  duration: number
  source: number
  /** 下载进度 0-100，仅下载中的任务使用 */
  downloadProgress: number
  /** 底部显示的副行文字 */
  subtitle: string
}

@Component
export struct LocalMusicPage {
  pathStack: NavPathStack = new NavPathStack()
  @State localSongs: LocalSongItem[] = []
  @State loading: boolean = true
  @State scanning: boolean = false

  aboutToAppear(): void {
    this.loadAll()
  }

  onPageShow(): void {
    this.loadAll()
  }

  private async loadAll(): Promise<void> {
    this.loading = true
    try {
      const allSongs = await DatabaseService.getAllSongs()
      const items: LocalSongItem[] = []

      for (let i = 0; i < allSongs.length; i++) {
        const s = allSongs[i]
        // source=0 扫描, source=2 下载完成
        if (s.source === 0 || s.source === 2) {
          const subtitle = s.source === 0 ? '本地扫描' : '已下载'
          items.push({
            id: s.id,
            title: s.title,
            artist: s.artist,
            filePath: s.filePath,
            coverUrl: s.coverUrl,
            duration: s.duration,
            source: s.source,
            downloadProgress: 100,
            subtitle: subtitle
          })
        }
      }

      // 合并 DownloadService 中正在下载的任务（可能尚未入库）
      const taskMap = DownloadService.getTasks()
      taskMap.forEach((task: DownloadTask) => {
        if (task.status === DownloadStatus.DOWNLOADING || task.status === DownloadStatus.PENDING) {
          // 避免重复已入库
          const exists = items.some((item: LocalSongItem) => item.id === `download_${task.songId}`)
          if (!exists) {
            items.push({
              id: `download_${task.songId}`,
              title: task.title,
              artist: task.artist,
              filePath: task.filePath,
              coverUrl: task.coverUrl,
              duration: 0,
              source: 2,
              downloadProgress: task.progress,
              subtitle: `下载中 ${task.progress}%`
            })
          }
        }
      })

      this.localSongs = items
    } catch (_) {
      this.localSongs = []
    } finally {
      this.loading = false
    }
  }

  private getCoverColor(index: number): string {
    return COVER_COLORS[index % COVER_COLORS.length]
  }

  private formatDuration(ms: number): string {
    if (ms <= 0) return ''
    const totalSec = Math.floor(ms / 1000)
    const min = Math.floor(totalSec / 60)
    const sec = totalSec % 60
    return `${min}:${sec.toString().padStart(2, '0')}`
  }

  private playSong(item: LocalSongItem): void {
    const song = Song.create({
      id: item.id,
      title: item.title,
      artist: item.artist,
      album: '',
      duration: item.duration,
      filePath: item.filePath,
      coverUrl: item.coverUrl,
      source: item.source,
      scanTime: Date.now()
    })
    AudioService.playSong(song)
  }

  private async deleteSong(index: number): Promise<void> {
    const item = this.localSongs[index]
    if (item === undefined) return
    try {
      if (item.source === 2 && item.id.startsWith('download_')) {
        const songId = item.id.substring('download_'.length)
        DownloadService.removeDownload(songId)
      } else {
        await DatabaseService.deleteSong(item.id)
      }
      const updated = this.localSongs.concat([])
      updated.splice(index, 1)
      this.localSongs = updated
      promptAction.showToast({ message: '已删除' })
    } catch (_) {
      promptAction.showToast({ message: '删除失败' })
    }
  }

  private async doScan(): Promise<void> {
    this.scanning = true
    try {
      const songs = await FileScanService.scan()
      if (songs.length > 0) {
        promptAction.showToast({ message: `找到 ${songs.length} 首歌曲` })
      } else {
        promptAction.showToast({ message: '未找到本地音乐文件' })
      }
      this.loadAll()
    } catch (_) {
      promptAction.showToast({ message: '扫描失败，请检查权限' })
    } finally {
      this.scanning = false
    }
  }

  build() {
    Stack({ alignContent: Alignment.Top }) {
      Column() {
        if (this.loading) {
          Column() {
            Text('加载中...')
              .fontSize(14).fontColor('#666666')
          }
          .width('100%').layoutWeight(1)
          .justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
        } else if (this.localSongs.length === 0) {
          Column() {
            Blank(80)
            Image($rawfile('icon_music.svg'))
              .width(48).height(48).fillColor('#555555').margin({ bottom: 12 })
            Text('暂无本地歌曲')
              .fontSize(15).fontColor('#666666').margin({ bottom: 4 })
            Text('点击右上角扫描图标扫描设备中的音乐')
              .fontSize(13).fontColor('#555555').margin({ bottom: 16 })
            Button('扫描本地音乐')
              .fontSize(14).fontColor('#121212')
              .backgroundColor('#D4AF37')
              .borderRadius(20)
              .height(36).padding({ left: 24, right: 24 })
              .enabled(!this.scanning)
              .onClick(() => { this.doScan() })
            Blank(16)
            Text('或在歌单歌曲上点击 ··· → 下载')
              .fontSize(12).fontColor('#444444')
            Blank(40)
          }
          .width('100%')
          .alignItems(HorizontalAlign.Center)
        } else {
          Scroll() {
            Column() {
              Blank(46)

              Row() {
                Text(`本地歌曲 · ${this.localSongs.length}首`)
                  .fontSize(13).fontColor('#888888')
              }
              .width('100%')
              .padding({ left: 16, right: 16, top: 8, bottom: 8 })

              ForEach(this.localSongs, (item: LocalSongItem, index: number) => {
                Row() {
                  Column() {
                    Image($rawfile('icon_music.svg'))
                      .width(18).height(18).fillColor('#FFFFFF')
                  }
                  .width(42).height(42)
                  .borderRadius(8)
                  .backgroundColor(this.getCoverColor(index))
                  .justifyContent(FlexAlign.Center)
                  .alignItems(HorizontalAlign.Center)

                  Column() {
                    Text(item.title)
                      .fontSize(15).fontColor('#FFFFFF')
                      .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })

                    if (item.downloadProgress < 100) {
                      Row() {
                        Progress({ value: item.downloadProgress, total: 100 })
                          .width(80).height(3)
                          .color('#D4AF37')
                          .backgroundColor('#333333')
                        Text(`${item.downloadProgress}%`)
                          .fontSize(11).fontColor('#999999')
                          .margin({ left: 8 })
                      }
                      .margin({ top: 4 })
                    } else {
                      Row() {
                        Text(item.artist)
                          .fontSize(12).fontColor('#666666')
                          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
                        if (item.subtitle.length > 0) {
                          Text(' · ')
                            .fontSize(11).fontColor('#444444')
                          Text(item.subtitle)
                            .fontSize(11).fontColor('#444444')
                        }
                      }
                      .margin({ top: 2 })
                    }
                  }
                  .alignItems(HorizontalAlign.Start)
                  .layoutWeight(1)
                  .margin({ left: 12 })

                  if (this.formatDuration(item.duration).length > 0) {
                    Text(this.formatDuration(item.duration))
                      .fontSize(12).fontColor('#666666')
                      .margin({ right: 12 })
                  }

                  if (item.downloadProgress >= 100) {
                    Image($rawfile('icon_trash.svg'))
                      .width(16).height(16).fillColor('#666666')
                      .onClick(() => { this.deleteSong(index) })
                  }
                }
                .width('100%')
                .height(56)
                .padding({ left: 16, right: 16 })
                .alignItems(VerticalAlign.Center)
                .onClick(() => {
                  if (item.downloadProgress >= 100) {
                    this.playSong(item)
                  }
                })
              }, (item: LocalSongItem) => item.id)

              Blank(24)
            }
          }
          .scrollable(ScrollDirection.Vertical)
          .scrollBar(BarState.Off)
          .layoutWeight(1)
          .width('100%')
        }
      }
      .width('100%').height('100%')

      Row() {
        Image($rawfile('icon_arrow_left.svg'))
          .width(22).height(22).fillColor('#FFFFFF')
          .onClick(() => { this.pathStack.pop() })

        Blank()

        Text('本地音乐')
          .fontSize(17).fontWeight(FontWeight.Bold).fontColor('#FFFFFF')

        Blank()

        Image($rawfile('icon_search.svg'))
          .width(20).height(20).fillColor('#FFFFFF')
          .onClick(() => { this.doScan() })
      }
      .width('100%')
      .height(46)
      .padding({ left: 16, right: 16, top: 10 })
      .alignItems(VerticalAlign.Center)
      .backgroundColor('rgba(18,18,18,0.95)')
    }
    .width('100%').height('100%')
    .backgroundColor('#121212')
  }
}

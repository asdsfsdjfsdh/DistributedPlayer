/**
 * SongActionSheet — 歌曲操作上拉抽屉
 *
 * 从底部滑入，包含：歌曲信息 + 下载 / 下一首播放 / 收藏/取消收藏 / 取消
 * 触发入口: PlaylistSongItem 的三点按钮 onMoreClick
 */
import { AudioService } from '../service/AudioService'
import { DownloadService } from '../service/DownloadService'
import { DownloadStatus } from '../model/DownloadTask'
import { Song } from '../model/Song'
import { AppConfig } from '../common/AppConfig'
import { promptAction } from '@kit.ArkUI'

export interface SongActionInfo {
  backendId: number
  title: string
  artist: string
  coverUrl: string
  isFavorited: boolean
  songId: string
}

@Component
export struct SongActionSheet {
  @Prop visible: boolean = false
  @Prop songInfo: SongActionInfo = {
    backendId: 0, title: '', artist: '', coverUrl: '', isFavorited: false, songId: ''
  }
  onClose: () => void = () => {}
  onToggleFavorite?: (backendId: number) => void
  onDownload?: (backendId: number, songId: string, title: string, artist: string, coverUrl: string) => void

  private isDownloaded(): boolean {
    return DownloadService.isDownloaded(this.songInfo.songId)
  }

  private isDownloading(): boolean {
    const task = DownloadService.getTask(this.songInfo.songId)
    return task !== undefined && task.status === DownloadStatus.DOWNLOADING
  }

  private getDownloadText(): string {
    if (this.isDownloaded()) return '已下载'
    if (this.isDownloading()) return '下载中...'
    return '下载'
  }

  private handleDownload(): void {
    if (this.isDownloaded()) {
      promptAction.showToast({ message: '歌曲已下载' })
      this.onClose()
      return
    }
    if (this.isDownloading()) {
      promptAction.showToast({ message: '正在下载中' })
      return
    }
    if (this.onDownload) {
      this.onDownload(this.songInfo.backendId, this.songInfo.songId,
        this.songInfo.title, this.songInfo.artist, this.songInfo.coverUrl)
    }
    this.onClose()
  }

  private handlePlayNext(): void {
    const song = Song.create({
      id: this.songInfo.songId,
      title: this.songInfo.title,
      artist: this.songInfo.artist,
      duration: 0,
      filePath: `${AppConfig.apiBaseUrl}/api/songs/${this.songInfo.backendId}/stream.mp3`,
      coverUrl: `${AppConfig.apiBaseUrl}/api/songs/${this.songInfo.backendId}/cover`,
      source: 1,
      scanTime: Date.now()
    })
    const playlist = AudioService.getPlaylist()
    const curIdx = AudioService.getCurrentIndex()
    playlist.splice(curIdx + 1, 0, song)
    this.onClose()
    promptAction.showToast({ message: '已添加到下一首播放' })
  }

  private handleToggleFavorite(): void {
    if (this.onToggleFavorite) {
      this.onToggleFavorite(this.songInfo.backendId)
    }
    this.onClose()
  }

  build() {
    if (!this.visible) {
      Column().width(0).height(0)
    } else {
      Stack() {
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor('rgba(0,0,0,0.5)')
          .onClick(() => { this.onClose() })

        Column() {
          Row() {
            Column()
              .width(28).height(4)
              .borderRadius(2)
              .backgroundColor('#555555')
          }
          .width('100%').height(24)
          .justifyContent(FlexAlign.Center)

          Row() {
            Column() {
              Image($rawfile('icon_music.svg'))
                .width(18).height(18).fillColor('#FFFFFF')
            }
            .width(40).height(40)
            .borderRadius(8)
            .backgroundColor(this.songInfo.coverUrl.length > 0 ? '#333333' : '#555555')
            .justifyContent(FlexAlign.Center)
            .alignItems(HorizontalAlign.Center)

            Column() {
              Text(this.songInfo.title)
                .fontSize(15).fontWeight(FontWeight.Medium).fontColor('#FFFFFF')
                .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
              Text(this.songInfo.artist)
                .fontSize(12).fontColor('#999999')
                .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
                .margin({ top: 2 })
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
            .margin({ left: 12 })
          }
          .width('100%')
          .padding({ left: 20, right: 20, top: 4, bottom: 12 })
          .alignItems(VerticalAlign.Center)

          Divider().color('#2A2A2A').strokeWidth(0.5).margin({ left: 20, right: 20 })

          Column() {
            this.buildActionRow('⬇', this.getDownloadText(), '#FFFFFF',
              !this.isDownloading(), () => { this.handleDownload() })
            this.buildActionRow('▶', '下一首播放', '#CCCCCC',
              true, () => { this.handlePlayNext() })
            this.buildActionRow(
              this.songInfo.isFavorited ? '♥' : '♡',
              this.songInfo.isFavorited ? '取消收藏' : '收藏',
              this.songInfo.isFavorited ? '#EC4141' : '#CCCCCC',
              true, () => { this.handleToggleFavorite() })
          }
          .width('100%')
          .padding({ top: 8, bottom: 8 })

          Divider().color('#2A2A2A').strokeWidth(0.5).margin({ left: 20, right: 20 })

          Text('取消')
            .fontSize(15).fontColor('#999999')
            .width('100%').height(48)
            .textAlign(TextAlign.Center)
            .onClick(() => { this.onClose() })

          Blank(20)
        }
        .width('100%')
        .backgroundColor('#1E1E1E')
        .borderRadius({ topLeft: 16, topRight: 16 })
      }
      .width('100%')
      .height('100%')
      .transition(TransitionEffect.OPACITY.animation({ duration: 280, curve: Curve.EaseOut }))
    }
  }

  @Builder
  buildActionRow(icon: string, label: string, color: string, enabled: boolean, action: () => void) {
    Row() {
      Text(icon)
        .fontSize(18)
        .fontColor(enabled ? color : '#555555')
        .margin({ right: 14 })

      Text(label)
        .fontSize(15)
        .fontColor(enabled ? color : '#555555')
        .layoutWeight(1)
    }
    .width('100%')
    .height(48)
    .padding({ left: 20, right: 20 })
    .alignItems(VerticalAlign.Center)
    .onClick(() => {
      if (enabled) {
        action()
      }
    })
  }
}

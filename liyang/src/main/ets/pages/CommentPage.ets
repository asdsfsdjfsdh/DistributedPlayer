/**
 * CommentPage — 评论页（歌单/单曲通用）
 *
 * 顶部: 目标信息头部（模糊封面 + 标题 + 播放栏）
 * 置顶: 精彩评论 2-3 条
 * 下方: 最新评论列表
 * 底部: 评论输入栏
 */
import { CachedImage } from '../components/CachedImage'
import { NetworkService, CommentItem, PlaylistDetailData, PlaylistSongData } from '../service/NetworkService'
import { AuthService } from '../service/AuthService'
import { AudioService } from '../service/AudioService'
import { AppConfig } from '../common/AppConfig'
import { Song } from '../model/Song'
import { promptAction } from '@kit.ArkUI'
import { hilog } from '@kit.PerformanceAnalysisKit'

const DOMAIN = 0x0018
const TAG = 'CommentPage'

interface TargetInfo {
  coverUrl: string
  title: string
  subtitle: string
}

interface SongApiData {
  id: number
  title: string
  artist: string
  album: string
  coverUrl: string
  duration: number
}

@Component
export struct CommentPage {
  pathStack: NavPathStack = new NavPathStack()
  targetType: number = 0
  targetId: number = 0
  @State comments: CommentItem[] = []
  @State total: number = 0
  @State current: number = 1
  @State pages: number = 0
  @State loading: boolean = true
  @State inputText: string = ''
  @State sending: boolean = false
  @State targetInfo: TargetInfo = { coverUrl: '', title: '加载中...', subtitle: '' }
  private controller: TextInputController = new TextInputController()

  aboutToAppear(): void {
    this.loadTargetInfo()
    this.loadComments(1)
  }

  private async loadTargetInfo(): Promise<void> {
    if (this.targetType === 0) {
      try {
        const resp = await NetworkService.getPlaylistDetail(this.targetId)
        if (resp && resp.code === 200 && resp.data) {
          this.targetInfo = {
            coverUrl: resp.data.coverUrl || '',
            title: resp.data.name || '未知歌单',
            subtitle: resp.data.description || `${(resp.data.songs || []).length}首`
          }
        }
      } catch (_) {
        this.targetInfo = { coverUrl: '', title: '歌单', subtitle: '' }
      }
    } else {
      try {
        const resp = await NetworkService.get<SongApiData>(`/api/songs/${this.targetId}`)
        if (resp && resp.code === 200 && resp.data) {
          const song: SongApiData = resp.data
          this.targetInfo = {
            coverUrl: song.coverUrl || `${AppConfig.apiBaseUrl}/api/songs/${this.targetId}/cover`,
            title: song.title || '未知歌曲',
            subtitle: song.artist || '未知歌手'
          }
        }
      } catch (_) {
        this.targetInfo = { coverUrl: '', title: '歌曲', subtitle: '' }
      }
    }
  }

  private async loadComments(page: number): Promise<void> {
    if (page === 1) { this.loading = true }
    try {
      const resp = await NetworkService.getComments(this.targetType, this.targetId, page, 20)
      if (resp && resp.code === 200 && resp.data) {
        if (page === 1) {
          this.comments = resp.data.records
        } else {
          this.comments = this.comments.concat(resp.data.records)
        }
        this.total = resp.data.total
        this.current = resp.data.current
        this.pages = resp.data.pages
      }
    } catch (e) {
      hilog.warn(DOMAIN, TAG, 'loadComments failed')
    } finally {
      this.loading = false
    }
  }

  private hasMore(): boolean {
    return this.current < this.pages
  }

  private getPinnedCount(): number {
    return Math.min(3, this.comments.length)
  }

  private getLatestCount(): number {
    const pinned = this.getPinnedCount()
    return Math.max(0, this.total - pinned)
  }

  private async sendComment(): Promise<void> {
    const text: string = this.inputText.trim()
    if (text.length === 0) {
      promptAction.showToast({ message: '请输入评论内容' })
      return
    }
    const logged: boolean = await AuthService.isLoggedIn()
    if (!logged) {
      promptAction.showToast({ message: '请先登录' })
      return
    }
    if (this.sending) { return }
    this.sending = true
    try {
      const resp = await NetworkService.postComment(this.targetType, this.targetId, text)
      if (resp && resp.code === 200 && resp.data) {
        this.comments = [resp.data].concat(this.comments)
        this.total = this.total + 1
        this.inputText = ''
        promptAction.showToast({ message: '评论成功' })
      } else {
        promptAction.showToast({ message: (resp && resp.message) ? resp.message : '评论失败' })
      }
    } catch (e) {
      promptAction.showToast({ message: '网络异常，请稍后再试' })
    } finally {
      this.sending = false
    }
  }

  private async deleteComment(commentId: number, idx: number): Promise<void> {
    try {
      const resp = await NetworkService.deleteComment(commentId)
      if (resp && resp.code === 200) {
        const list: CommentItem[] = this.comments.concat([])
        list.splice(idx, 1)
        this.comments = list
        this.total = Math.max(0, this.total - 1)
        promptAction.showToast({ message: '已删除' })
      } else {
        promptAction.showToast({ message: (resp && resp.message) ? resp.message : '删除失败' })
      }
    } catch (e) {
      promptAction.showToast({ message: '操作失败' })
    }
  }

  private formatTime(s: string): string {
    if (!s || s.length === 0) return ''
    return s.replace('T', ' ').substring(0, 16)
  }

  private playTarget(): void {
    if (this.targetType === 0) {
      this.playPlaylist()
    } else {
      this.playSong()
    }
  }

  private async playPlaylist(): Promise<void> {
    try {
      const resp = await NetworkService.getPlaylistDetail(this.targetId)
      if (!resp || resp.code !== 200 || !resp.data) {
        promptAction.showToast({ message: '加载歌单失败' })
        return
      }
      const songs = resp.data.songs || []
      if (songs.length === 0) {
        promptAction.showToast({ message: '歌单为空' })
        return
      }
      const list: Song[] = songs.map((s: PlaylistSongData) => Song.create({
        id: `online_${s.id}`,
        title: s.title,
        artist: s.artist || '未知',
        album: s.album || '',
        duration: (s.duration || 0) * 1000,
        filePath: `${AppConfig.apiBaseUrl}/api/songs/${s.id}/stream.mp3`,
        coverUrl: s.coverUrl || `${AppConfig.apiBaseUrl}/api/songs/${s.id}/cover`,
        source: 1,
        scanTime: Date.now()
      }))
      AudioService.setPlaylist(list, 0)
      this.pathStack.pushPathByName('PlayerPage', '')
    } catch (_) {
      promptAction.showToast({ message: '加载失败' })
    }
  }

  private async playSong(): Promise<void> {
    const song = Song.create({
      id: `online_${this.targetId}`,
      title: this.targetInfo.title,
      artist: this.targetInfo.subtitle,
      duration: 0,
      filePath: `${AppConfig.apiBaseUrl}/api/songs/${this.targetId}/stream.mp3`,
      coverUrl: this.targetInfo.coverUrl,
      source: 1,
      scanTime: Date.now()
    })
    AudioService.playSong(song)
  }

  build() {
    Column() {
      // ===== 顶部导航栏 =====
      Row() {
        Image($rawfile('icon_arrow_left.svg'))
          .width(22).height(22).fillColor('#FFFFFF')
          .onClick(() => { this.pathStack.pop() })
        Text(`评论 (${this.total})`)
          .fontSize(17).fontWeight(FontWeight.Medium).fontColor('#FFFFFF')
          .margin({ left: 12 })
        Blank()
      }
      .width('100%')
      .height(46)
      .padding({ left: 16, right: 16, top: 10 })
      .alignItems(VerticalAlign.Center)
      .backgroundColor('#121212')

      if (this.loading) {
        Column() {
          Text('加载中...').fontSize(14).fontColor('#666666')
        }
        .width('100%').layoutWeight(1)
        .justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
      } else {
        Scroll() {
          Column() {
            // ===== 目标信息头部 =====
            this.buildTargetHeader()

            // ===== 播放操作栏 =====
            Row() {
              Button() {
                Image($rawfile('icon_play.svg'))
                  .width(16).height(16).fillColor('#FFFFFF')
              }
              .width(44).height(44).borderRadius(22)
              .backgroundColor('#EC4141')
              .margin({ right: 12 })
              .onClick(() => { this.playTarget() })

              Column() {
                Text('播放全部')
                  .fontSize(16).fontWeight(FontWeight.Medium).fontColor('#FFFFFF')
                  .margin({ bottom: 2 })
                Text(`${this.total}条评论`)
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
            .backgroundColor('rgba(18,18,18,0.5)')

            Divider().color('#222222').strokeWidth(0.5)

            // ===== 精彩评论 =====
            if (this.comments.length > 0) {
              Row() {
                Text('精彩评论')
                  .fontSize(15).fontWeight(FontWeight.Bold).fontColor('#FFFFFF')
              }
              .width('100%')
              .padding({ left: 16, right: 16, top: 16, bottom: 4 })

              ForEach(this.comments.slice(0, this.getPinnedCount()),
                (item: CommentItem, idx: number) => {
                this.buildPinnedComment(item, idx)
              }, (item: CommentItem) => `pinned-${item.id}`)

              if (this.comments.length > this.getPinnedCount()) {
                Divider().color('#222222').strokeWidth(0.5).margin({ left: 16, right: 16, top: 4, bottom: 8 })

                Row() {
                  Text(`最新评论 (${this.getLatestCount()})`)
                    .fontSize(15).fontWeight(FontWeight.Bold).fontColor('#FFFFFF')
                }
                .width('100%')
                .padding({ left: 16, right: 16, top: 8, bottom: 4 })
              }

              ForEach(this.comments.slice(this.getPinnedCount()),
                (item: CommentItem, idx: number) => {
                this.buildCommentRow(item, idx + this.getPinnedCount())
              }, (item: CommentItem) => `latest-${item.id}`)
            } else {
              Column() {
                Text('还没有评论，来抢沙发~')
                  .fontSize(15).fontColor('#666666')
                  .margin({ top: 60 })
              }
              .width('100%')
              .alignItems(HorizontalAlign.Center)
            }

            if (this.hasMore()) {
              Row() {
                Text('加载更多').fontSize(13).fontColor('#888888')
              }
              .width('100%').height(48).justifyContent(FlexAlign.Center)
              .onClick(() => { this.loadComments(this.current + 1) })
            }

            Blank(16)
          }
          .width('100%')
        }
        .scrollable(ScrollDirection.Vertical)
        .scrollBar(BarState.Off)
        .layoutWeight(1)
        .width('100%')
      }

      // ===== 底部输入栏 =====
      Row() {
        TextInput({ text: this.inputText, placeholder: '说点什么...', controller: this.controller })
          .layoutWeight(1)
          .height(38)
          .backgroundColor('#1E1E1E')
          .fontColor('#FFFFFF')
          .placeholderColor('#666666')
          .fontSize(14)
          .borderRadius(19)
          .padding({ left: 16, right: 16 })
          .maxLength(500)
          .onChange((value: string) => { this.inputText = value })

        Text('发送')
          .fontSize(14)
          .fontColor(this.inputText.trim().length > 0 ? '#FFFFFF' : '#666666')
          .backgroundColor(this.inputText.trim().length > 0 ? '#EC4141' : '#2A2A2A')
          .height(38)
          .borderRadius(19)
          .padding({ left: 18, right: 18 })
          .textAlign(TextAlign.Center)
          .margin({ left: 10 })
          .onClick(() => { this.sendComment() })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 8 })
      .alignItems(VerticalAlign.Center)
      .backgroundColor('#161616')
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#121212')
  }

  @Builder
  buildTargetHeader() {
    Stack({ alignContent: Alignment.Top }) {
      if (this.targetInfo.coverUrl.length > 0) {
        CachedImage({
          url: this.targetInfo.coverUrl,
          imgWidth: '100%',
          imgHeight: 280,
          imgRadius: 0,
          fallbackColor: '#1A1A1A'
        })
          .width('100%')
          .height(280)
          .blur(50)
          .brightness(0.25)
      } else {
        Column()
          .width('100%')
          .height(280)
          .linearGradient({ angle: 180, colors: [['#2A2A2A', 0.0], ['#1A1A1A', 1.0]] })
      }

      Column() {
        if (this.targetInfo.coverUrl.length > 0) {
          CachedImage({
            url: this.targetInfo.coverUrl,
            imgWidth: 140,
            imgHeight: 140,
            imgRadius: 12,
            fallbackColor: '#2A2A2A'
          })
            .width(140).height(140)
            .margin({ bottom: 10 })
        } else {
          Column() {
            Image(this.targetType === 0 ? $rawfile('icon_music.svg') : $rawfile('icon_music.svg'))
              .width(36).height(36).fillColor('#888888')
          }
          .width(140).height(140)
          .borderRadius(12)
          .backgroundColor('#2A2A2A')
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
          .margin({ bottom: 10 })
        }

        Text(this.targetInfo.title)
          .fontSize(22)
          .fontWeight(FontWeight.Medium)
          .fontColor('#FFFFFF')
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .margin({ bottom: 4 })

        Text(this.targetInfo.subtitle)
          .fontSize(13)
          .fontColor('#999999')
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .margin({ bottom: 6 })

        Row() {
          Text(this.targetType === 0 ? '歌单' : '单曲')
            .fontSize(12).fontColor('#FFFFFF')
            .padding({ left: 10, right: 10, top: 4, bottom: 4 })
            .borderRadius(4)
            .backgroundColor('rgba(255,255,255,0.15)')
            .margin({ right: 8 })
          Text(`${this.total}条评论`)
            .fontSize(12).fontColor('#999999')
        }
      }
      .width('100%')
      .alignItems(HorizontalAlign.Center)
      .padding({ top: 30, bottom: 16 })
    }
    .width('100%')
  }

  @Builder
  buildPinnedComment(item: CommentItem, idx: number) {
    Column() {
      Row() {
        if (item.avatarUrl && item.avatarUrl.length > 0) {
          CachedImage({
            url: item.avatarUrl,
            imgWidth: 44,
            imgHeight: 44,
            imgRadius: 22,
            fallbackColor: '#D4885A'
          })
        } else {
          Column() {
            Image($rawfile('icon_avatar.svg'))
              .width(22).height(22).fillColor('#FFFFFF')
          }
          .width(44).height(44)
          .borderRadius(22)
          .backgroundColor('#D4885A')
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
        }

        Column() {
          Row() {
            Row() {
              Image($rawfile('icon_heart_filled.svg'))
                .width(12).height(12).fillColor('#EC4141')
                .margin({ right: 4 })
              Text('精彩')
                .fontSize(11).fontColor('#EC4141')
            }
            .padding({ left: 6, right: 6, top: 1, bottom: 1 })
            .borderRadius(3)
            .border({ width: 0.5, color: '#EC4141' })
            .margin({ right: 8 })

            Text(item.nickname || '用户')
              .fontSize(13).fontColor('#D4AF37').layoutWeight(1)
              .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })

            if (item.isMine === true) {
              Text('删除')
                .fontSize(12).fontColor('#EC4141')
                .padding({ left: 8, right: 4 })
                .onClick(() => { this.deleteComment(item.id, idx) })
            }
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)
          .margin({ bottom: 4 })

          Text(item.content)
            .fontSize(15).fontColor('#E8E8E8')
            .width('100%')

          Text(this.formatTime(item.createdAt))
            .fontSize(11).fontColor('#666666')
            .margin({ top: 6 })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
        .margin({ left: 12 })
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 12, bottom: 12 })
  }

  @Builder
  buildCommentRow(item: CommentItem, idx: number) {
    Row() {
      if (item.avatarUrl && item.avatarUrl.length > 0) {
        CachedImage({
          url: item.avatarUrl,
          imgWidth: 40,
          imgHeight: 40,
          imgRadius: 20,
          fallbackColor: '#D4885A'
        })
      } else {
        Column() {
          Image($rawfile('icon_avatar.svg'))
            .width(20).height(20).fillColor('#FFFFFF')
        }
        .width(40).height(40)
        .borderRadius(20)
        .backgroundColor('#D4885A')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      }

      Column() {
        Row() {
          Text(item.nickname || '用户')
            .fontSize(13).fontColor('#999999').layoutWeight(1)
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          if (item.isMine === true) {
            Text('删除')
              .fontSize(12).fontColor('#EC4141')
              .padding({ left: 8, right: 4 })
              .onClick(() => { this.deleteComment(item.id, idx) })
          }
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        Text(item.content)
          .fontSize(15).fontColor('#E8E8E8')
          .margin({ top: 4 })
          .width('100%')

        Text(this.formatTime(item.createdAt))
          .fontSize(11).fontColor('#666666')
          .margin({ top: 6 })
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
      .margin({ left: 12 })
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 14, bottom: 14 })
    .alignItems(VerticalAlign.Top)
  }
}

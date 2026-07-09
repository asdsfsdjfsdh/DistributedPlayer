/**
 * CommentPage — 评论页（歌单/单曲通用）
 *
 * 顶部导航（标题含评论数）→ 评论列表（头像+昵称+内容+时间，自己评论可删）→ 底部输入栏
 * 参数：targetType(0=歌单 1=单曲) + targetId
 */
import { CachedImage } from '../components/CachedImage'
import { NetworkService, CommentItem } from '../service/NetworkService'
import { AuthService } from '../service/AuthService'
import { promptAction } from '@kit.ArkUI'
import { hilog } from '@kit.PerformanceAnalysisKit'

const DOMAIN = 0x0018
const TAG = 'CommentPage'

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
  private controller: TextInputController = new TextInputController()

  aboutToAppear(): void {
    this.loadComments(1)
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

      // ===== 评论列表 =====
      if (this.loading) {
        Column() {
          Text('加载中...').fontSize(14).fontColor('#666666')
        }
        .width('100%').layoutWeight(1)
        .justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
      } else {
        Scroll() {
          Column() {
            if (this.comments.length === 0) {
              Column() {
                Text('还没有评论，来抢沙发~')
                  .fontSize(15).fontColor('#666666')
                  .margin({ top: 100 })
              }
              .width('100%')
              .alignItems(HorizontalAlign.Center)
            }

            ForEach(this.comments, (item: CommentItem, idx: number) => {
              this.buildCommentRow(item, idx)
            }, (item: CommentItem) => item.id.toString())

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

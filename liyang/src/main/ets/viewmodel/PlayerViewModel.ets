/**
 * PlayerViewModel — 播放栏视图模型
 *
 * 持有播放栏状态与业务逻辑，供 MainPage 创建并通过 @ObjectLink 传递给 MiniPlayerBar。
 * 使用 @Observed 装饰，确保子组件能响应状态变更。
 */
import { PlayerBarState } from '../components/MiniPlayerBar'
import { hilog } from '@kit.PerformanceAnalysisKit'

const DOMAIN = 0x0008
const TAG = 'PlayerViewModel'

@Observed
export class PlayerViewModel {
  barState: PlayerBarState = PlayerBarState.EMPTY
  songName: string = ''
  artistName: string = ''

  /**
   * 检查本地播放历史记录
   * 有历史 → PAUSED 状态 + 显示歌曲信息
   * 无历史 → EMPTY 状态
   */
  checkLastPlayHistory(): void {
    // TODO: 从 DatabaseService 读取最后播放记录
    hilog.info(DOMAIN, TAG, '播放历史检查 — 暂无记录，设为 EMPTY 状态')
    this.barState = PlayerBarState.EMPTY
  }

  /**
   * 播放 / 暂停切换
   */
  togglePlay(): void {
    if (this.barState === PlayerBarState.EMPTY) {
      hilog.warn(DOMAIN, TAG, '无歌曲可播放')
      return
    }
    if (this.barState === PlayerBarState.PAUSED) {
      this.barState = PlayerBarState.PLAYING
      hilog.info(DOMAIN, TAG, 'PAUSED → PLAYING')
    } else {
      this.barState = PlayerBarState.PAUSED
      hilog.info(DOMAIN, TAG, 'PLAYING → PAUSED')
    }
  }

  /**
   * 打开歌单
   */
  openPlaylist(): void {
    // TODO: 打开当前播放列表 / 歌单弹窗
    hilog.info(DOMAIN, TAG, '歌单按钮点击')
  }
}

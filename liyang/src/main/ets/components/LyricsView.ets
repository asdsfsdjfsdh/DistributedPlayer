/**
 * LyricsView — LRC 歌词同步展示组件
 *
 * - 解析 LRC 格式文本：[mm:ss.xx] 歌词文本
 * - 根据 currentTime 高亮当前行
 * - 自动滚动使当前行居中
 * - 无歌词时显示占位文字
 */
import { hilog } from '@kit.PerformanceAnalysisKit'

const DOMAIN = 0x000B
const TAG = 'LyricsView'

/**
 * LRC 歌词行
 */
export interface LrcLine {
  /** 该行起始时间（ms） */
  time: number
  /** 歌词文本 */
  text: string
}

/**
 * LRC 解析器
 * 格式：[mm:ss.xx] 歌词文本
 */
export class LyricsParser {
  /**
   * 解析 LRC 文本为歌词行数组（按时间升序）
   */
  static parse(content: string): LrcLine[] {
    const lines: LrcLine[] = []
    const regex = /\[(\d{2}):(\d{2})\.(\d{2,3})\](.*)/
    const rawLines = content.split('\n')
    for (const line of rawLines) {
      const match = line.match(regex)
      if (match !== null && match.length >= 5) {
        const min = parseInt(match[1])
        const sec = parseInt(match[2])
        const msStr = match[3].padEnd(3, '0')
        const ms = parseInt(msStr)
        lines.push({
          time: min * 60000 + sec * 1000 + ms,
          text: match[4].trim()
        })
      }
    }
    lines.sort((a, b) => a.time - b.time)
    hilog.info(DOMAIN, TAG, 'Parsed %{public}d lrc lines', lines.length)
    return lines
  }

  /**
   * 找到 currentTime 对应的当前行索引（-1 表示在第一行之前）
   */
  static findCurrentIndex(lines: LrcLine[], currentTime: number): number {
    let index = -1
    for (let i = 0; i < lines.length; i++) {
      if (lines[i].time <= currentTime) {
        index = i
      } else {
        break
      }
    }
    return index
  }
}

@Component
export struct LyricsView {
  /** 解析后的歌词行列表 */
  lyrics: LrcLine[] = []
  /** 当前播放时间（ms） */
  currentTime: number = 0

  /** 滚动控制器 */
  private scroller: Scroller = new Scroller()

  build() {
    if (this.lyrics.length === 0) {
      // 占位文字
      Column() {
        Text('暂无歌词，请欣赏音乐')
          .fontSize(14)
          .fontColor('#666666')
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
    } else {
      Scroll(this.scroller) {
        Column() {
          ForEach(this.lyrics, (line: LrcLine, index: number) => {
            Text(line.text)
              .fontSize(this.isCurrentLine(index) ? 18 : 14)
              .fontWeight(this.isCurrentLine(index) ? FontWeight.Bold : FontWeight.Normal)
              .fontColor(this.isCurrentLine(index) ? '#2C2C2C' : '#999999')
              .textAlign(TextAlign.Center)
              .width('100%')
              .padding({ top: 8, bottom: 8, left: 24, right: 24 })
              .lineHeight(24)
          }, (line: LrcLine, i: number) => `${i}`)
        }
        .width('100%')
        .padding({ top: 120, bottom: 120 })
      }
      .width('100%')
      .height('100%')
      .align(Alignment.Center)
      .scrollBar(BarState.Off)
    }
  }

  private isCurrentLine(index: number): boolean {
    return LyricsParser.findCurrentIndex(this.lyrics, this.currentTime) === index
  }
}
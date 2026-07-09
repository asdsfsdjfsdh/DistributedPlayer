/**
 * SleepTimerService — 定时关闭（睡眠定时器）
 *
 * 到点后自动暂停播放。基于 setTimeout，支持设置/取消/查询剩余。
 */
import { AudioService } from './AudioService'
import { hilog } from '@kit.PerformanceAnalysisKit'

const DOMAIN = 0x0019
const TAG = 'SleepTimerService'

type TimerCallback = () => void

export class SleepTimerService {
  private static timerId: number = -1
  private static endTime: number = 0
  private static minutes: number = 0
  private static listeners: TimerCallback[] = []

  static addListener(cb: TimerCallback): void { SleepTimerService.listeners.push(cb) }
  static removeListener(cb: TimerCallback): void {
    const i = SleepTimerService.listeners.indexOf(cb)
    if (i >= 0) { SleepTimerService.listeners.splice(i, 1) }
  }
  private static notify(): void {
    for (const cb of SleepTimerService.listeners) { cb() }
  }

  /** 设置定时（分钟）。<=0 视为取消 */
  static setTimer(minutes: number): void {
    SleepTimerService.cancel()
    if (minutes <= 0) { return }
    const ms = minutes * 60 * 1000
    SleepTimerService.minutes = minutes
    SleepTimerService.endTime = Date.now() + ms
    SleepTimerService.timerId = setTimeout(() => {
      hilog.info(DOMAIN, TAG, '定时到点，暂停播放')
      AudioService.pause()
      SleepTimerService.timerId = -1
      SleepTimerService.endTime = 0
      SleepTimerService.minutes = 0
      SleepTimerService.notify()
    }, ms)
    SleepTimerService.notify()
  }

  static cancel(): void {
    if (SleepTimerService.timerId >= 0) {
      clearTimeout(SleepTimerService.timerId)
      SleepTimerService.timerId = -1
    }
    SleepTimerService.endTime = 0
    SleepTimerService.minutes = 0
    SleepTimerService.notify()
  }

  static isActive(): boolean { return SleepTimerService.timerId >= 0 }

  /** 当前设置的分钟数（未激活为 0） */
  static getMinutes(): number { return SleepTimerService.isActive() ? SleepTimerService.minutes : 0 }

  static getRemainingMs(): number {
    if (!SleepTimerService.isActive()) { return 0 }
    return Math.max(0, SleepTimerService.endTime - Date.now())
  }

  /** 剩余时间文本 "mm:ss"，未激活返回空串 */
  static getRemainingText(): string {
    const ms = SleepTimerService.getRemainingMs()
    if (ms <= 0) { return '' }
    const totalSec = Math.ceil(ms / 1000)
    const m = Math.floor(totalSec / 60)
    const s = totalSec % 60
    const ss = s < 10 ? '0' + s.toString() : s.toString()
    return m.toString() + ':' + ss
  }
}

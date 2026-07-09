/**
 * SleepTimerDialog — 定时关闭选择弹窗（App 深色风格）
 *
 * 选项：15 / 30 / 60 / 90 分钟，已开启时额外显示「关闭定时」。
 * 选择后通过 onSelect 回调（0 表示取消定时）。
 */
import { SleepTimerService } from '../service/SleepTimerService'

interface TimerOption {
  label: string
  minutes: number
}

@CustomDialog
export struct SleepTimerDialog {
  controller: CustomDialogController
  onSelect?: (minutes: number) => void

  @State activeMinutes: number = 0

  private options: TimerOption[] = [
    { label: '15 分钟', minutes: 15 },
    { label: '30 分钟', minutes: 30 },
    { label: '60 分钟', minutes: 60 },
    { label: '90 分钟', minutes: 90 }
  ]

  aboutToAppear(): void {
    this.activeMinutes = SleepTimerService.getMinutes()
  }

  private choose(minutes: number): void {
    if (this.onSelect) { this.onSelect(minutes) }
    this.controller.close()
  }

  build() {
    Column() {
      Text('定时关闭')
        .fontSize(18)
        .fontWeight(FontWeight.Medium)
        .fontColor('#FFFFFF')
        .margin({ top: 22, bottom: 4 })

      Text(this.activeMinutes > 0 ? '播放将在到点后自动暂停' : '选择一段时间后自动停止播放')
        .fontSize(12)
        .fontColor('#999999')
        .margin({ bottom: 12 })

      // 选项列表
      ForEach(this.options, (opt: TimerOption) => {
        Row() {
          Text(opt.label)
            .fontSize(16)
            .fontColor(this.activeMinutes === opt.minutes ? '#C4A88C' : '#FFFFFF')
            .layoutWeight(1)
          if (this.activeMinutes === opt.minutes) {
            Image($rawfile('icon_check_circle.svg'))
              .width(18).height(18).fillColor('#C4A88C')
          }
        }
        .width('100%')
        .height(52)
        .padding({ left: 24, right: 24 })
        .alignItems(VerticalAlign.Center)
        .onClick(() => { this.choose(opt.minutes) })
      })

      // 关闭定时（仅激活时显示）
      if (this.activeMinutes > 0) {
        Row() {
          Text('关闭定时')
            .fontSize(16)
            .fontColor('#EC4141')
            .layoutWeight(1)
        }
        .width('100%')
        .height(52)
        .padding({ left: 24, right: 24 })
        .alignItems(VerticalAlign.Center)
        .onClick(() => { this.choose(0) })
      }

      Divider().color('#2A2A2A').strokeWidth(0.5).margin({ top: 4 })

      Button('取消')
        .fontSize(16)
        .fontColor('#999999')
        .backgroundColor(Color.Transparent)
        .width('100%')
        .height(52)
        .onClick(() => { this.controller.close() })
    }
    .width('82%')
    .backgroundColor('#1F1F1F')
    .borderRadius(16)
    .padding({ bottom: 6 })
  }
}

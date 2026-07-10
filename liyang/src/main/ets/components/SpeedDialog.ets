/**
 * SpeedDialog — 播放倍速选择弹窗（App 深色风格）
 *
 * 选项：0.5 / 0.75 / 1.0 / 1.25 / 1.5 / 2.0，高亮当前档。
 * 选择后通过 onSelect 回调返回数值倍速。
 */
import { AudioService } from '../service/AudioService'

interface SpeedOption {
  label: string
  value: number
}

@CustomDialog
export struct SpeedDialog {
  controller: CustomDialogController
  onSelect?: (speed: number) => void

  @State current: number = 1.0

  private options: SpeedOption[] = [
    { label: '0.5x', value: 0.5 },
    { label: '0.75x', value: 0.75 },
    { label: '1.0x（正常）', value: 1.0 },
    { label: '1.25x', value: 1.25 },
    { label: '1.5x', value: 1.5 },
    { label: '2.0x', value: 2.0 }
  ]

  aboutToAppear(): void {
    this.current = AudioService.getSpeed()
  }

  private choose(value: number): void {
    if (this.onSelect) { this.onSelect(value) }
    this.controller.close()
  }

  build() {
    Column() {
      Text('播放速度')
        .fontSize(18)
        .fontWeight(FontWeight.Medium)
        .fontColor('#FFFFFF')
        .margin({ top: 22, bottom: 12 })

      ForEach(this.options, (opt: SpeedOption) => {
        Row() {
          Text(opt.label)
            .fontSize(16)
            .fontColor(this.current === opt.value ? '#C4A88C' : '#FFFFFF')
            .layoutWeight(1)
          if (this.current === opt.value) {
            Image($rawfile('icon_check_circle.svg'))
              .width(18).height(18).fillColor('#C4A88C')
          }
        }
        .width('100%')
        .height(52)
        .padding({ left: 24, right: 24 })
        .alignItems(VerticalAlign.Center)
        .onClick(() => { this.choose(opt.value) })
      })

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

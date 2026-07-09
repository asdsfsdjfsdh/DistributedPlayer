/**
 * PlaylistManageDrawer — 歌单管理底部抽屉
 *
 * 黑金高级质感，深色模式。包含视图切换分段控件、功能菜单项、默认访问设置。
 * 作为 MainPage Stack 中的 overlay 使用。
 */
import { promptAction } from '@kit.ArkUI'

@Component
export struct PlaylistManageDrawer {
  @Prop visible: boolean = false
  @Prop viewMode: number = 0
  @Prop defaultCategory: number = 1
  onClose: () => void = () => {}
  onViewModeChange: (mode: number) => void = () => {}
  onCreatePlaylist: () => void = () => {}
  onDefaultCategoryChange: (cat: number) => void = () => {}

  build() {
    if (this.visible) {
      Column() {
        Column() {
          Column()
            .width(36)
            .height(4)
            .borderRadius(2)
            .backgroundColor('rgba(255,255,255,0.2)')
            .margin({ top: 12, bottom: 16 })

          Row() {
            Text('歌单管理')
              .fontSize(18)
              .fontWeight(FontWeight.Bold)
              .fontColor('#FFFFFF')
            Blank()
            Image($rawfile('icon_back.svg'))
              .width(20)
              .height(20)
              .fillColor('#999999')
              .onClick(() => this.onClose())
          }
          .width('100%')
          .padding({ left: 20, right: 20 })
          .margin({ bottom: 20 })

          this.buildSegmentControl()

          Column()
            .width('100%')
            .height(1)
            .backgroundColor('rgba(255,255,255,0.04)')
            .margin({ top: 20, bottom: 4 })

          this.buildMenuItems()

          Column()
            .width('100%')
            .height(1)
            .backgroundColor('rgba(255,255,255,0.04)')
            .margin({ top: 4, bottom: 8 })

          this.buildDefaultSetting()
        }
        .width('100%')
        .backgroundColor('#141414')
        .borderRadius({ topLeft: 24, topRight: 24 })
        .padding({ bottom: 34 })
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.End)
      .backgroundColor('rgba(0,0,0,0.5)')
      .onClick(() => this.onClose())
      .zIndex(100)
    }
  }

  @Builder
  buildSegmentControl() {
    Row() {
      this.buildSegmentItem(0, $rawfile('icon_list_view.svg'), '列表视图')
      this.buildSegmentItem(1, $rawfile('icon_grid_view.svg'), '封面视图')
    }
    .width('100%')
    .padding({ left: 20, right: 20 })
    .height(48)
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  buildSegmentItem(mode: number, icon: Resource, label: string) {
    Row() {
      Image(icon)
        .width(20)
        .height(20)
        .fillColor(this.viewMode === mode ? '#D4AF37' : 'rgba(255,255,255,0.4)')

      Text(label)
        .fontSize(13)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.viewMode === mode ? '#D4AF37' : 'rgba(255,255,255,0.4)')
        .margin({ left: 8 })

      Blank()

      Image(this.viewMode === mode ? $rawfile('icon_check_circle.svg') : $rawfile('icon_uncheck_circle.svg'))
        .width(20)
        .height(20)
    }
    .layoutWeight(1)
    .height(40)
    .padding({ left: 12, right: 12 })
    .backgroundColor(this.viewMode === mode ? 'rgba(212,175,55,0.1)' : 'rgba(255,255,255,0.04)')
    .borderRadius(10)
    .margin({ right: mode === 0 ? 6 : 0, left: mode === 0 ? 0 : 6 })
    .onClick(() => {
      this.onViewModeChange(mode)
    })
  }

  @Builder
  buildMenuItems() {
    Column() {
      this.buildMenuItem($rawfile('icon_sort.svg'), '更改排序', () => {
        promptAction.showToast({ message: '排序功能即将上线' })
      })
      this.buildMenuItem($rawfile('icon_add_playlist.svg'), '新建歌单', () => {
        this.onClose()
        this.onCreatePlaylist()
      })
      this.buildMenuItem($rawfile('icon_restore.svg'), '恢复歌单', () => {
        promptAction.showToast({ message: '恢复功能即将上线' })
      })
      this.buildMenuItem($rawfile('icon_import_music.svg'), '一键导入外部音乐', () => {
        promptAction.showToast({ message: '导入功能即将上线' })
      })
    }
    .width('100%')
    .padding({ left: 20, right: 20 })
  }

  @Builder
  buildMenuItem(icon: Resource, label: string, onClick: () => void) {
    Row() {
      Image(icon)
        .width(22)
        .height(22)
        .fillColor('#D4AF37')

      Text(label)
        .fontSize(14)
        .fontColor('#FFFFFF')
        .margin({ left: 12 })
    }
    .width('100%')
    .height(52)
    .padding({ left: 4, right: 4 })
    .alignItems(VerticalAlign.Center)
    .borderRadius(8)
    .onClick(() => onClick())
  }

  @Builder
  buildDefaultSetting() {
    Row() {
      Image($rawfile('icon_location.svg'))
        .width(22)
        .height(22)
        .fillColor('#D4AF37')

      Text('将「创建」设置为默认访问')
        .fontSize(14)
        .fontColor('#FFFFFF')
        .margin({ left: 12 })
        .layoutWeight(1)

      Toggle({ type: ToggleType.Switch, isOn: this.defaultCategory === 1 })
        .width(44)
        .height(26)
        .selectedColor('#D4AF37')
        .switchPointColor('#FFFFFF')
        .onChange((isOn: boolean) => {
          this.onDefaultCategoryChange(isOn ? 1 : 2)
        })
    }
    .width('100%')
    .height(52)
    .padding({ left: 24, right: 20 })
    .alignItems(VerticalAlign.Center)
  }
}

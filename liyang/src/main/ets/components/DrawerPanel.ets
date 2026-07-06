/**
 * DrawerPanel — 左侧滑出式抽屉侧边栏
 *
 * 73% 屏宽，右侧 16vp 圆角，含：用户栏 / VIP卡 / 活动横幅 / 功能列表 / 底部按钮
 */
interface DrawerFunctionItem {
  icon: Resource
  label: string
  badge?: string
  subtext?: string
}

interface DrawerGroup {
  items: DrawerFunctionItem[]
}

@Component
export struct DrawerPanel {
  @Prop nickname: string = ''
  @Prop open: boolean = false
  onClose: () => void = () => {}

  private drawerGroups: DrawerGroup[] = [
    {
      items: [
        { icon: $rawfile('icon_music.svg'), label: '我的消息', badge: '99+' },
        { icon: $rawfile('icon_music.svg'), label: '我的云贝', subtext: '已拥有云贝' },
        { icon: $rawfile('icon_music.svg'), label: '装扮中心', subtext: '我的主题' },
        { icon: $rawfile('icon_music.svg'), label: '创作者中心' },
      ]
    },
    {
      items: [
        { icon: $rawfile('icon_music.svg'), label: '最近播放', subtext: '共128首' },
        { icon: $rawfile('icon_music.svg'), label: '定时关闭' },
      ]
    },
    {
      items: [
        { icon: $rawfile('icon_music.svg'), label: '商城' },
        { icon: $rawfile('icon_music.svg'), label: '云村有票' },
        { icon: $rawfile('icon_music.svg'), label: '云推歌' },
        { icon: $rawfile('icon_music.svg'), label: '我的客服' },
      ]
    }
  ]

  build() {
    Row() {
      this.buildPanel()

      Column()
        .layoutWeight(1)
        .height('100%')
        .backgroundColor('#80000000')
        .opacity(this.open ? 1 : 0)
        .hitTestBehavior(this.open ? HitTestMode.Default : HitTestMode.None)
        .animation({ duration: 280, curve: Curve.EaseOut })
        .onClick(() => this.onClose())
    }
    .width('100%')
    .height('100%')
    .hitTestBehavior(this.open ? HitTestMode.Default : HitTestMode.None)
  }

  @Builder
  buildPanel() {
    Column() {
      Scroll() {
        Column() {
          this.buildUserBar()
          this.buildVipCard()
          this.buildPromoBanner()
          this.buildFunctionList()
        }
      }
      .scrollable(ScrollDirection.Vertical)
      .scrollBar(BarState.Off)
      .layoutWeight(1)
      .width('100%')

      this.buildBottomBar()
    }
    .width('73%')
    .height('100%')
    .backgroundColor('#1A1A1A')
    .borderRadius({ topRight: 16, bottomRight: 16 })
    .translate({ x: this.open ? 0 : '-100%' })
    .hitTestBehavior(this.open ? HitTestMode.Default : HitTestMode.None)
    .animation({ duration: 280, curve: Curve.EaseOut })
  }

  @Builder
  buildUserBar() {
    Row() {
      Column() {
        if (this.nickname.length > 0) {
          Text(this.nickname.charAt(0).toUpperCase())
            .fontSize(18).fontColor('#FFFFFF')
        } else {
          Image($rawfile('icon_avatar.svg'))
            .width(18).height(18).fillColor('#FFFFFF')
        }
      }
      .width(40).height(40).borderRadius(20)
      .backgroundColor('#555555')
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)

      Row() {
        Text(this.nickname || '诸葛道生')
          .fontSize(16).fontColor('#FFFFFF')
          .margin({ left: 12 })
        Image($rawfile('icon_search.svg'))
          .width(8).height(8).fillColor('#FFFFFF')
          .margin({ left: 4 })
      }

      Blank()

      Row() {
        Image($rawfile('icon_music.svg')).width(22).height(22).fillColor('#B3B3B3')
        Image($rawfile('icon_music.svg')).width(22).height(22).fillColor('#B3B3B3').margin({ left: 16 })
        Image($rawfile('icon_search.svg')).width(22).height(22).fillColor('#B3B3B3').margin({ left: 16 })
        Image($rawfile('icon_search.svg')).width(22).height(22).fillColor('#B3B3B3').margin({ left: 16 })
      }
    }
    .width('100%')
    .height(65)
    .padding({ left: 16, right: 16 })
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  buildVipCard() {
    Column() {
      Row() {
        Column() {
          Row() {
            Text('黑胶VIP·伍')
              .fontSize(18).fontWeight(FontWeight.Bold).fontColor('#FFFFFF')
            Image($rawfile('icon_search.svg'))
              .width(12).height(12).fillColor('#FFFFFF').margin({ left: 4 })
          }
          .margin({ bottom: 4 })
          Text('尊享超20项黑胶VIP特权')
            .fontSize(12).fontColor('#B3B3B3')
        }
        .alignItems(HorizontalAlign.Start)
        Blank()
        Button('会员中心')
          .fontSize(14).fontColor('#3D2E1A')
          .backgroundColor('#FFFFFF')
          .borderRadius(16).height(32)
          .padding({ left: 16, right: 16 })
      }
      .width('100%')
      .margin({ bottom: 8 })

      Row() {
        Text('学生特惠SVIP 8元/月')
          .fontSize(13).fontColor('#C4A88C')
        Blank()
        Row() {
          Text('立享优惠')
            .fontSize(13).fontColor('#C4A88C')
          Image($rawfile('icon_search.svg'))
            .width(10).height(10).fillColor('#C4A88C').margin({ left: 2 })
        }
      }
      .width('100%')
    }
    .width('100%')
    .padding({ top: 16, bottom: 16, left: 16, right: 16 })
    .borderRadius(16)
    .linearGradient({
      angle: 135,
      colors: [['#5C2A1E', 0.0], ['#3A1A12', 0.6], ['#2E1A0E', 1.0]]
    })
    .margin({ left: 16, right: 16, top: 12 })
  }

  @Builder
  buildPromoBanner() {
    Column() {
      Row() {
        Image($rawfile('icon_music.svg'))
          .width(24).height(24).fillColor('#5C2A1E')
        Text('限时！最高送108天SVIP')
          .fontSize(15).fontWeight(FontWeight.Bold).fontColor('#5C2A1E')
          .margin({ left: 8 })
        Blank()
        Row() {
          Text('立抢').fontSize(14).fontColor('#5C2A1E')
          Image($rawfile('icon_search.svg'))
            .width(10).height(10).fillColor('#5C2A1E').margin({ left: 2 })
        }
      }
      .width('100%')
      .padding({ left: 16, right: 16 })
      .alignItems(VerticalAlign.Center)
    }
    .width('100%').height(50).borderRadius(12)
    .linearGradient({
      angle: 180,
      colors: [['#F5D5B8', 0.0], ['#E8C4A0', 1.0]]
    })
    .justifyContent(FlexAlign.Center)
    .margin({ left: 16, right: 16, top: 0 })
  }

  @Builder
  buildFunctionList() {
    Column() {
      ForEach(this.drawerGroups, (group: DrawerGroup, groupIndex: number) => {
        if (groupIndex > 0) {
          Row()
            .width('100%').height(1)
            .backgroundColor('#333333')
            .margin({ left: 48, right: 16, top: 8, bottom: 8 })
        }
        ForEach(group.items, (item: DrawerFunctionItem) => {
          Row() {
            Image(item.icon)
              .width(20).height(20).fillColor('#B3B3B3')
            Text(item.label)
              .fontSize(15).fontColor('#FFFFFF')
              .margin({ left: 12 }).layoutWeight(1)
            if (item.badge !== undefined) {
              Text(item.badge!)
                .fontSize(12).fontColor('#FFFFFF')
                .padding({ left: 8, right: 8, top: 2, bottom: 2 })
                .borderRadius(11).backgroundColor('#EC4141')
                .height(22)
            }
            if (item.subtext !== undefined) {
              Text(item.subtext!)
                .fontSize(13).fontColor('#999999')
            }
          }
          .width('100%').height(52)
          .padding({ left: 16, right: 16 })
          .alignItems(VerticalAlign.Center)
        })
      })
    }
    .width('100%')
    .borderRadius(16)
    .backgroundColor('#1E1E1E')
    .margin({ left: 16, right: 16, top: 12 })
    .padding({ top: 4, bottom: 4 })
  }

  @Builder
  buildBottomBar() {
    Row() {
      Row() {
        Image($rawfile('icon_music.svg')).width(20).height(20).fillColor('#FFFFFF')
        Text('设置').fontSize(15).fontColor('#FFFFFF').margin({ left: 8 })
      }
      .layoutWeight(1).height(48).borderRadius(12)
      .backgroundColor('#2E2E2E')
      .justifyContent(FlexAlign.Center)
      .alignItems(VerticalAlign.Center)
      .margin({ right: 6 })
      .onClick(() => this.onClose())

      Row() {
        Image($rawfile('icon_grid.svg')).width(20).height(20).fillColor('#FFFFFF')
        Text('更多').fontSize(15).fontColor('#FFFFFF').margin({ left: 8 })
      }
      .layoutWeight(1).height(48).borderRadius(12)
      .backgroundColor('#2E2E2E')
      .justifyContent(FlexAlign.Center)
      .alignItems(VerticalAlign.Center)
      .margin({ left: 6 })
      .onClick(() => this.onClose())
    }
    .width('100%')
    .padding({ left: 16, right: 16, bottom: 24 })
    .margin({ top: 20 })
  }
}

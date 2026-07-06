/**
 * BottomTabBar — 底部导航栏
 * 4 Tab：首页 / 搜索 / 笔记 / 我的
 * 选中态暖白色粗体，「笔记」项支持红点角标
 */
export interface TabData {
  label: string
}

@Component
export struct BottomTabBar {
  @Prop currentTab: number = 0
  @Prop noteBadge: boolean = false
  onTabChange: (index: number) => void = () => {}

  private tabs: TabData[] = [
    { label: '首页' },
    { label: '搜索' },
    { label: '笔记' },
    { label: '我的' }
  ]

  build() {
    Row() {
      ForEach(this.tabs, (item: TabData, index: number) => {
        Stack() {
          Column() {
            Text(item.label)
              .fontSize(12)
              .fontWeight(this.currentTab === index ? FontWeight.Bold : FontWeight.Normal)
              .fontColor(this.currentTab === index ? '#FFFFFF' : '#999999')
          }
          .layoutWeight(1)
          .height(56)
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
          .onClick(() => {
            this.onTabChange(index)
          })

          // 笔记红点角标
          if (index === 2 && this.noteBadge) {
            Column()
              .width(7)
              .height(7)
              .borderRadius(3.5)
              .backgroundColor('#EC4141')
              .position({ x: '65%', y: 10 })
          }
        }
        .layoutWeight(1)
      })
    }
    .width('100%')
    .height(56)
    .backgroundColor('#121212')
  }
}

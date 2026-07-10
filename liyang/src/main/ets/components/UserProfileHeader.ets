/**
 * UserProfileHeader — 「我的」页面个人信息区（不含导航）
 *
 * 暖棕渐变背景 + 头像(白边) + 昵称·VIP + 徽章 + 四组统计 + 功能按钮。
 * 导航栏由外部 Stack 覆盖层固定渲染。
 */
import { UserProfileData, FunctionButtonData } from '../common/HomeData'
import { CachedImage } from './CachedImage'

@Component
export struct UserProfileHeader {
  @Prop profile: UserProfileData = {
    avatarColor: '#D4885A',
    avatarUrl: '',
    nickname: '',
    vipBadge: '',
    badgeCount: 0,
    following: 0,
    followers: 0,
    level: 0,
    listenHours: 0
  }
  @Prop buttons: FunctionButtonData[] = []
  onButtonClick: (index: number) => void = (_: number) => {}
  onNavigateFollowing: () => void = () => {}
  onNavigateFollowers: () => void = () => {}
  onNavigateLevel: () => void = () => {}

  build() {
    Column() {
      Column() {
        if (this.profile.avatarUrl.length > 0) {
          // 网络头像 — 走 CachedImage 缓存 + 圆形裁切 + 白描边
          CachedImage({
            url: this.profile.avatarUrl,
            imgWidth: 68,
            imgHeight: 68,
            imgRadius: 34,
            fallbackColor: this.profile.avatarColor
          })
            .border({ width: 2, color: '#E6D5C0' })
            .margin({ bottom: 10 })
        } else {
          // 兜底 — 本地 SVG + 色块（保留原 P0 视觉）
          Column() {
            Image($rawfile('icon_avatar.svg'))
              .width(32)
              .height(32)
              .fillColor('#FFFFFF')
          }
          .width(68)
          .height(68)
          .borderRadius(34)
          .backgroundColor(this.profile.avatarColor)
          .border({ width: 2, color: '#E6D5C0' })
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
          .margin({ bottom: 10 })
        }

        // 昵称 + 唱片图标 + VIP 标签
        Row() {
          Text(this.profile.nickname)
            .fontSize(17)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')

          // Row() {
          //   Column()
          //     .width(10).height(10).borderRadius(5)
          //     .backgroundColor('#D4B896')
          //
          //   Column()
          //     .width(4).height(4).borderRadius(2)
          //     .backgroundColor('#2A1F18')
          //     .position({ x: 3, y: 3 })
          // }
          // .width(12).height(12)
          // .margin({ left: 6 })

          // Text(this.profile.vipBadge)
          //   .fontSize(10)
          //   .fontColor('#D4B896')
          //   .padding({ left: 5, right: 5, top: 2, bottom: 2 })
          //   .borderRadius(4)
          //   .backgroundColor('#2A1F18')
          //   .margin({ left: 4 })
        }
        .margin({ bottom: 6 })

        // 徽章图标 + 枚数
        // Row() {
        //   Column()
        //     .width(5).height(8).borderRadius(1)
        //     .backgroundColor('#B3B3B3')
        //     .margin({ right: 2 })
        //
        //   Column()
        //     .width(9).height(12)
        //     .border({ width: 1.5, color: '#B3B3B3' })
        //     .borderRadius({ topLeft: 4, topRight: 4, bottomLeft: 1, bottomRight: 1 })
        //
        //   Text(this.profile.badgeCount.toString() + '枚徽章')
        //     .fontSize(11)
        //     .fontColor('#B3B3B3')
        //     .margin({ left: 4 })
        // }
        // .margin({ bottom: 16 })

        // ===== 单行四组统计（可点击导航）=====
        Row() {
          Text(this.profile.following.toString() + ' 关注')
            .fontSize(13).fontColor('#FFFFFF')
            .onClick(() => this.onNavigateFollowing())

          Text('  ').fontSize(13)

          Text(this.profile.followers.toString() + ' 粉丝')
            .fontSize(13).fontColor('#FFFFFF')
            .onClick(() => this.onNavigateFollowers())

          Text('  ').fontSize(13)

          Text('Lv.' + this.profile.level.toString())
            .fontSize(13).fontColor('#D4AF37')
            .onClick(() => this.onNavigateLevel())

          Text('  ').fontSize(13)

          Text(this.profile.listenHours.toString() + ' 小时')
            .fontSize(13).fontColor('#FFFFFF')
        }
        .margin({ bottom: 20 })
      }
      .alignItems(HorizontalAlign.Center)

      // ===== 功能按钮栏 =====
      Row() {
        ForEach(this.buttons, (btn: FunctionButtonData, index: number) => {
          if (index < this.buttons.length - 1) {
            Row() {
              Image(btn.icon)
                .width(14).height(14)
                .fillColor('#FFFFFF')

              Text(btn.label)
                .fontSize(13)
                .fontColor('#FFFFFF')
                .margin({ left: 5 })
            }
            .layoutWeight(1)
            .height(42)
            .borderRadius(14)
            .backgroundColor('#6B4C3B')
            .justifyContent(FlexAlign.Center)
            .alignItems(VerticalAlign.Center)
            .margin({ right: 8 })
            .onClick(() => {
              this.onButtonClick(index)
            })
          } else {
            Row() {
              Image(btn.icon)
                .width(16).height(16)
                .fillColor('#FFFFFF')
            }
            .width(42).height(42)
            .borderRadius(14)
            .backgroundColor('#6B4C3B')
            .justifyContent(FlexAlign.Center)
            .alignItems(VerticalAlign.Center)
            .onClick(() => {
              this.onButtonClick(index)
            })
          }
        })
      }
      .width('86%')
      .justifyContent(FlexAlign.SpaceEvenly)
    }
    .width('100%')
    .padding({ top: 46, bottom: 20 })
    .linearGradient({
      angle: 180,
      colors: [['#B87A50', 0.0], ['#3A2A1E', 0.65], ['#1A1A1A', 1.0]]
    })
  }
}

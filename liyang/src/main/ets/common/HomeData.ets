/**
 * HomeData — 首页 Mock 数据与工具类
 *
 * 提供首页功能卡片、推荐歌曲、「我的」页面用户数据、歌单列表等静态数据，
 * 后续接入后端 API 后替换为真实数据源。
 */

export interface FeatureCardData {
  title: string
  subtitle: string
  bgColor: string
  icon: Resource
}

export interface RecommendSongData {
  id: string
  title: string
  artist: string
  coverColor: string
}

export interface UserProfileData {
  avatarColor: string
  /** 网络头像 URL; 为空则回退到 avatarColor + 本地 SVG 占位 */
  avatarUrl: string
  nickname: string
  vipBadge: string
  badgeCount: number
  following: number
  followers: number
  level: number
  listenHours: number
}

export interface FunctionButtonData {
  label: string
  icon: Resource
}

export interface PlaylistEntryData {
  id: string
  name: string
  coverColor: string
  /** 歌单网络封面 URL; 为空则回退到 coverColor 占位 */
  coverUrl: string
  songCount: number
  playCount: string
  creatorName: string
  isFavorite: boolean
}

export class HomeData {
  static getFeatureCards(): FeatureCardData[] {
    return [
      { title: '每日推荐', subtitle: '为你精选好歌', bgColor: '#EC4141', icon: $rawfile('icon_music.svg') },
      { title: '私人漫游', subtitle: '发现更多音乐', bgColor: '#4A90D9', icon: $rawfile('icon_music.svg') },
      { title: '雷达歌单', subtitle: '探索音乐新世界', bgColor: '#7B68EE', icon: $rawfile('icon_music.svg') },
      { title: '排行榜', subtitle: '热门榜单TOP50', bgColor: '#E67E22', icon: $rawfile('icon_music.svg') },
      { title: '新歌推荐', subtitle: '本周最新上线', bgColor: '#2ECC71', icon: $rawfile('icon_music.svg') },
      { title: '歌单广场', subtitle: '发现更多歌单', bgColor: '#E74C3C', icon: $rawfile('icon_music.svg') },
    ]
  }

  static getRecommendSongs(): RecommendSongData[] {
    return [
      { id: '1', title: '晴天', artist: '周杰伦', coverColor: '#4A90D9' },
      { id: '2', title: '七里香', artist: '周杰伦', coverColor: '#E67E22' },
      { id: '3', title: '夜曲', artist: '周杰伦', coverColor: '#7B68EE' },
      { id: '4', title: '稻香', artist: '周杰伦', coverColor: '#2ECC71' },
      { id: '5', title: '青花瓷', artist: '周杰伦', coverColor: '#E74C3C' },
      { id: '6', title: '简单爱', artist: '周杰伦', coverColor: '#3498DB' },
      { id: '7', title: '东风破', artist: '周杰伦', coverColor: '#9B59B6' },
      { id: '8', title: '起风了', artist: '买辣椒也用券', coverColor: '#1ABC9C' },
      { id: '9', title: '错位时空', artist: '艾辰', coverColor: '#F39C12' },
    ]
  }

  static getProfileData(): UserProfileData {
    return {
      avatarColor: '#D4885A',
      avatarUrl: '',
      nickname: '音乐爱好者',
      vipBadge: 'VIP·伍',
      badgeCount: 39,
      following: 15,
      followers: 2,
      level: 9,
      listenHours: 2638
    }
  }

  static getFunctionButtons(): FunctionButtonData[] {
    return [
      { label: '最近', icon: $rawfile('icon_clock.svg') },
      { label: '本地', icon: $rawfile('icon_download.svg') },
      { label: '网盘', icon: $rawfile('icon_cloud.svg') },
      { label: '会员', icon: $rawfile('icon_diamond.svg') },
      { label: '', icon: $rawfile('icon_grid.svg') },
    ]
  }

  static getPlaylistCategories(): string[] {
    return ['近期', '创建⁸', '收藏²⁰']
  }

  static getPlaylistEntries(): PlaylistEntryData[] {
    return [
      { id: 'p1', name: '我喜欢的音乐', coverColor: '#EC4141', coverUrl: '', songCount: 128, playCount: '12.6万', creatorName: '音乐爱好者', isFavorite: true },
      { id: 'p2', name: '欧美精选', coverColor: '#4A90D9', coverUrl: '', songCount: 45, playCount: '3.8万', creatorName: '音乐爱好者', isFavorite: false },
      { id: 'p3', name: '华语经典', coverColor: '#E67E22', coverUrl: '', songCount: 86, playCount: '6.2万', creatorName: '音乐爱好者', isFavorite: false },
      { id: 'p4', name: '轻音乐精选', coverColor: '#2ECC71', coverUrl: '', songCount: 32, playCount: '1.5万', creatorName: '音乐爱好者', isFavorite: false },
      { id: 'p5', name: '跑步专用', coverColor: '#7B68EE', coverUrl: '', songCount: 21, playCount: '8千', creatorName: '音乐爱好者', isFavorite: false },
      { id: 'p6', name: '深夜电台', coverColor: '#1ABC9C', coverUrl: '', songCount: 56, playCount: '2.1万', creatorName: '音乐爱好者', isFavorite: false },
      { id: 'p7', name: '每日推荐', coverColor: '#E74C3C', coverUrl: '', songCount: 93, playCount: '9.3万', creatorName: '系统推荐', isFavorite: false },
      { id: 'p8', name: '最新收藏', coverColor: '#F39C12', coverUrl: '', songCount: 17, playCount: '6千', creatorName: '音乐爱好者', isFavorite: false },
    ]
  }

  /**
   * 将数组按指定大小分块
   */
  static chunkArray<T>(array: T[], size: number): T[][] {
    const result: T[][] = []
    for (let i = 0; i < array.length; i += size) {
      result.push(array.slice(i, i + size))
    }
    return result
  }
}

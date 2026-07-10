import { http } from '@kit.NetworkKit'
import { BusinessError, SuppressWarnings, SuppressWarningsType } from '@kit.BasicServicesKit'
import { hilog } from '@kit.PerformanceAnalysisKit'
import { AppConfig } from '../common/AppConfig'

const DOMAIN = 0x0001
const TAG = 'NetworkService'

/**
 * HTTP 通用响应结构（对应后端 Result<T>）
 */
export interface ApiResponse<T> {
  code: number
  message: string
  data: T
}

/**
 * 登录响应数据结构
 */
export interface LoginResponseData {
  token: string
  userId: number
  nickname: string
  email: string
  avatarUrl: string
}

/**
 * 用户资料响应数据结构（含统计）
 */
export interface UserProfileApiData {
  id: number
  nickname: string
  email: string
  avatarUrl: string
  authType: number
  theme: number
  listenHours: number
  level: number
  following: number
  followers: number
  playlistCount: number
  hoursToNextLevel: number
}

/**
 * 网络请求服务 — 统一封装 @ohos.net.http
 * - 自动注入 JWT Token（Authorization: Bearer <token>）
 * - 统一解析后端 Result<T> 响应格式
 */
@SuppressWarnings({ rules: [SuppressWarningsType.PERMISSION] })
export class NetworkService {
  private static token: string = ''

  /** 设置认证 Token（登录成功后调用） */
  static setToken(token: string): void {
    NetworkService.token = token
  }

  /** 获取当前 Token */
  static getToken(): string {
    return NetworkService.token
  }

  /** 清除 Token（退出登录） */
  static clearToken(): void {
    NetworkService.token = ''
  }

  /**
   * 发送 GET 请求
   */
  static async get<T>(path: string): Promise<ApiResponse<T>> {
    return NetworkService.request<T>(http.RequestMethod.GET, path)
  }

  /**
   * 发送 POST 请求
   */
  static async post<T>(path: string, body?: Record<string, Object>): Promise<ApiResponse<T>> {
    return NetworkService.request<T>(http.RequestMethod.POST, path, body)
  }

  /**
   * 发送 PUT 请求
   */
  static async put<T>(path: string, body?: Record<string, Object>): Promise<ApiResponse<T>> {
    return NetworkService.request<T>(http.RequestMethod.PUT, path, body)
  }

  /**
   * 发送 DELETE 请求
   */
  static async delete<T>(path: string): Promise<ApiResponse<T>> {
    return NetworkService.request<T>(http.RequestMethod.DELETE, path)
  }

  // ==================== 收藏快捷方法 ====================

  /**
   * 分页查询当前用户收藏歌曲
   */
  static async getFavorites(page: number, size: number): Promise<ApiResponse<FavoritePageData>> {
    const result = await NetworkService.get<FavoritePageData>(`/api/favorites?page=${page}&size=${size}`)
    return result
  }

  /**
   * 添加收藏 — body { "songId": 11 }
   */
  static async addFavorite(songId: number): Promise<ApiResponse<void>> {
    const body: Record<string, Object> = { 'songId': songId }
    return NetworkService.post<void>('/api/favorites', body)
  }

  /**
   * 取消收藏
   */
  static async removeFavorite(songId: number): Promise<ApiResponse<void>> {
    return NetworkService.delete<void>(`/api/favorites/${songId}`)
  }

  // ==================== 内部方法 ====================

  /**
   * 构建请求头
   */
  private static buildHeaders(): Record<string, string> {
    const headers: Record<string, string> = {
      'Content-Type': 'application/json'
    }
    if (NetworkService.token.length > 0) {
      headers['Authorization'] = `Bearer ${NetworkService.token}`
    }
    return headers
  }

  /**
   * 核心请求方法
   */
  private static request<T>(
    method: http.RequestMethod,
    path: string,
    body?: Record<string, Object>
  ): Promise<ApiResponse<T>> {
    return new Promise<ApiResponse<T>>((resolve, reject) => {
      const httpRequest = http.createHttp()
      const url = `${AppConfig.apiBaseUrl}${path}`

      let extraData: string | Object | ArrayBuffer | undefined = undefined
      if (body !== undefined && body !== null) {
        const bodyObj: Record<string, string | number | boolean> = {}
        const keys = Object.keys(body)
        for (let i = 0; i < keys.length; i++) {
          const k = keys[i]
          const v = body[k]
          if (v !== undefined && v !== null) {
            if (typeof v === 'string' || typeof v === 'number' || typeof v === 'boolean') {
              bodyObj[k] = v
            } else {
              bodyObj[k] = String(v)
            }
          }
        }
        extraData = JSON.stringify(bodyObj)
      }

      const options: http.HttpRequestOptions = {
        method: method,
        header: NetworkService.buildHeaders(),
        extraData: extraData,
        expectDataType: http.HttpDataType.STRING,
        connectTimeout: AppConfig.connectTimeout,
        readTimeout: AppConfig.readTimeout
      }

      httpRequest.request(url, options, (err: BusinessError, data: http.HttpResponse) => {
        if (err) {
          hilog.error(DOMAIN, TAG, 'HTTP请求失败, path: %{public}s, message: %{public}s', path, err.message)
          reject(new Error(`网络请求失败: ${err.message}`))
          httpRequest.destroy()
          return
        }

        // 401/403 鉴权失败 — 提前拦截, 不解析空 body
        if (data.responseCode === 401 || data.responseCode === 403) {
          const reason = data.responseCode === 401 ? '未登录' : '无权限'
          hilog.warn(DOMAIN, TAG, '鉴权失败 path=%{public}s, http=%{public}d', path, data.responseCode)
          reject(new Error(reason))
          httpRequest.destroy()
          return
        }

        try {
          const responseText = data.result as string
          const response: ApiResponse<T> = JSON.parse(responseText)
          resolve(response)
        } catch (parseErr) {
          hilog.error(DOMAIN, TAG, '响应JSON解析失败, path: %{public}s, error: %{public}s',
            path, JSON.stringify(parseErr))
          reject(new Error(`响应解析失败: ${(parseErr as Error).message}`))
        }
        httpRequest.destroy()
      })
    })
  }

  // ==================== 推荐歌曲 ====================

  static async getRecommendedSongs(size: number): Promise<ApiResponse<RecommendSongApiData[]>> {
    return NetworkService.get<RecommendSongApiData[]>(`/api/public/songs/recommend?size=${size}`)
  }

  // ==================== 用户资料 ====================

  static async getMyProfile(): Promise<ApiResponse<UserProfileApiData>> {
    return NetworkService.get<UserProfileApiData>('/api/user/profile')
  }

  static async updateProfile(nickname: string, avatarUrl: string, theme: number): Promise<ApiResponse<void>> {
    const body: Record<string, Object> = {}
    if (nickname.length > 0) { body['nickname'] = nickname }
    if (avatarUrl.length > 0) { body['avatarUrl'] = avatarUrl }
    body['theme'] = theme
    return NetworkService.put<void>('/api/user/profile', body)
  }

  // ==================== 关注 ====================

  static async followUser(userId: number): Promise<ApiResponse<void>> {
    return NetworkService.post<void>(`/api/user/follow/${userId}`)
  }

  static async unfollowUser(userId: number): Promise<ApiResponse<void>> {
    return NetworkService.delete<void>(`/api/user/follow/${userId}`)
  }

  static async getFollowing(): Promise<ApiResponse<FollowUserData[]>> {
    return NetworkService.get<FollowUserData[]>('/api/user/following')
  }

  static async getFollowers(): Promise<ApiResponse<FollowUserData[]>> {
    return NetworkService.get<FollowUserData[]>('/api/user/followers')
  }

  // ==================== 评论 ====================

  static async getComments(targetType: number, targetId: number, page: number, size: number): Promise<ApiResponse<CommentPageData>> {
    return NetworkService.get<CommentPageData>(
      `/api/comments?targetType=${targetType}&targetId=${targetId}&page=${page}&size=${size}`
    )
  }

  static async postComment(targetType: number, targetId: number, content: string): Promise<ApiResponse<CommentItem>> {
    const body: Record<string, Object> = { 'targetType': targetType, 'targetId': targetId, 'content': content }
    return NetworkService.post<CommentItem>('/api/comments', body)
  }

  static async deleteComment(commentId: number): Promise<ApiResponse<void>> {
    return NetworkService.delete<void>(`/api/comments/${commentId}`)
  }

  // ==================== 搜索 ====================

  static async search(keyword: string, songsPage: number, artistsPage: number, playlistsPage: number, usersPage: number, size: number): Promise<ApiResponse<SearchResultData>> {
    return NetworkService.get<SearchResultData>(
      `/api/search?q=${encodeURIComponent(keyword)}&songsPage=${songsPage}&artistsPage=${artistsPage}&playlistsPage=${playlistsPage}&usersPage=${usersPage}&size=${size}`
    )
  }

  // ==================== 播放历史 ====================

  /**
   * 分页查询当前用户播放历史
   */
  static async getHistory(page: number, size: number): Promise<ApiResponse<HistoryPageData>> {
    return NetworkService.get<HistoryPageData>(`/api/history?page=${page}&size=${size}`)
  }

  /**
   * 上报一次播放记录 — body { "songId": 11, "progress": 0 }
   */
  static async recordHistory(songId: number, progress: number): Promise<ApiResponse<void>> {
    const body: Record<string, Object> = { 'songId': songId, 'progress': progress }
    return NetworkService.post<void>('/api/history', body)
  }

  // ==================== 歌单 ====================

  /**
   * 官方歌单列表（公开，无需认证）
   */
  static async getPublicPlaylists(size: number): Promise<ApiResponse<PublicPlaylistItemData[]>> {
    return NetworkService.get<PublicPlaylistItemData[]>(`/api/public/playlists?size=${size}`)
  }

  /**
   * 我的歌单（默认+自建，需认证）
   */
  static async getMyPlaylists(): Promise<ApiResponse<PlaylistItemData[]>> {
    return NetworkService.get<PlaylistItemData[]>('/api/playlists/my')
  }

  /**
   * 收藏的歌单列表（需认证）
   */
  static async getFavoritePlaylists(): Promise<ApiResponse<PlaylistItemData[]>> {
    return NetworkService.get<PlaylistItemData[]>('/api/playlists/favorites')
  }

  /**
   * 歌单详情（含歌曲）
   */
  static async getPlaylistDetail(id: number): Promise<ApiResponse<PlaylistDetailData>> {
    return NetworkService.get<PlaylistDetailData>(`/api/playlists/${id}`)
  }

  /**
   * 收藏歌单
   */
  static async favoritePlaylist(id: number): Promise<ApiResponse<void>> {
    return NetworkService.post<void>(`/api/playlists/${id}/favorite`)
  }

  /**
   * 取消收藏歌单
   */
  static async unfavoritePlaylist(id: number): Promise<ApiResponse<void>> {
    return NetworkService.delete<void>(`/api/playlists/${id}/favorite`)
  }

  /**
   * 创建歌单
   */
  static async createPlaylist(name: string, description?: string, coverUrl?: string): Promise<ApiResponse<PlaylistItemData>> {
    const body: Record<string, Object> = {
      "name": name,
      "description": description || '',
      "coverUrl": coverUrl || ''
    }
    return NetworkService.post<PlaylistItemData>('/api/playlists', body)
  }

  /**
   * 编辑歌单
   */
  static async updatePlaylist(id: number, name: string, description?: string, coverUrl?: string): Promise<ApiResponse<void>> {
    const body: Record<string, Object> = {
      "name": name,
      "description": description || '',
      "coverUrl": coverUrl || ''
    }
    return NetworkService.put<void>(`/api/playlists/${id}`, body)
  }

  /**
   * 删除歌单
   */
  static async deletePlaylist(id: number): Promise<ApiResponse<void>> {
    return NetworkService.delete<void>(`/api/playlists/${id}`)
  }

  // ==================== 榜单 ====================

  static async getRankings(): Promise<ApiResponse<RankingData[]>> {
    return NetworkService.get<RankingData[]>('/api/rankings')
  }

  static async getRankingItems(rankingId: number, size: number): Promise<ApiResponse<RankingItemData[]>> {
    return NetworkService.get<RankingItemData[]>(`/api/rankings/${rankingId}/items?size=${size}`)
  }
}

/**
 * 收藏歌曲数据 — 对应后端 /api/favorites 返回的 Page<Song>
 *
 * - id: Song 主键 (BIGINT)，即 Favorite.songId 的外键引用值
 * - songId: 在线歌曲外部唯一标识 (VARCHAR)，不同于 Song.id 主键
 */
export interface FavoriteSongData {
  id: number
  songId: string
  title: string
  artist: string
  album: string
  duration: number
  coverUrl: string
  filePath: string
}

export interface FavoritePageData {
  records: FavoriteSongData[]
  total: number
  size: number
  current: number
  pages: number
}

/** 推荐歌曲 — 对应后端 SongListItemVO */
export interface RecommendSongApiData {
  id: number
  title: string
  artist: string
  album: string
  duration: number
  coverUrl: string
}

/**
 * 播放历史记录中的嵌套歌曲对象 — 对应后端 Page<Map> records.song
 */
export interface HistorySongData {
  id: number
  title: string
  artist: string
  album: string
  duration: number
  coverUrl: string
  filePath: string
}

/**
 * 单条播放历史记录
 */
export interface HistoryRecordData {
  id: number
  progress: number
  playedAt: string
  song: HistorySongData
}

/**
 * 播放历史分页响应 — 对应后端 Result<Page<Map>>
 */
export interface HistoryPageData {
  records: HistoryRecordData[]
  total: number
  size: number
  current: number
  pages: number
}

/** 公开歌单项 — 对应 PublicPlaylistItemVO */
export interface PublicPlaylistItemData {
  id: number
  name: string
  coverUrl: string
  description: string
  songCount: number
}

/** 我的/收藏歌单项 — 对应 /api/playlists/my 和 /favorites */
export interface PlaylistItemData {
  id: number
  name: string
  coverUrl: string
  description: string
  type: number
  songCount: number
}

/** 歌单详情中的歌曲 — 对应 Song 实体 */
export interface PlaylistSongData {
  id: number
  songId: string
  title: string
  artist: string
  album: string
  duration: number
  coverUrl: string
  playUrl: string
  filePath: string
}

/** 歌单详情 — 对应 /api/playlists/{id} */
export interface PlaylistDetailData {
  id: number
  name: string
  coverUrl: string
  description: string
  userId: number
  type: number
  createdAt: string
  songs: PlaylistSongData[]
}

/** 榜单定义 */
export interface RankingData {
  id: number
  name: string
  typeKey: string
  description: string
  sortOrder: number
}

/** 榜单项 */
export interface RankingItemData {
  rank: number
  songId: number
  title: string
  artist: string
  coverUrl: string
  tag: string
  rankChange: number
}

/** 关注/粉丝用户 */
export interface FollowUserData {
  userId: number
  nickname: string
  avatarUrl: string
  followedAt?: string
  isFollowing?: boolean
}

/** 评论项 */
export interface CommentItem {
  id: number
  userId: number
  nickname: string
  avatarUrl: string
  content: string
  createdAt: string
  isMine?: boolean
}

/** 评论分页结果 */
export interface CommentPageData {
  records: CommentItem[]
  total: number
  current: number
  pages: number
}

/** 搜索歌曲 */
export interface SongSearchItem {
  id: number
  title: string
  artist: string
  album: string
  duration: number
  coverUrl: string
}

/** 搜索歌单 */
export interface PlaylistSearchItem {
  id: number
  name: string
  coverUrl: string
  type: number
  songCount: number
}

/** 搜索用户 */
export interface UserSearchItem {
  id: number
  nickname: string
  avatarUrl: string
  isFollowing?: boolean
}

/** 搜索歌手 */
export interface ArtistSearchItem {
  name: string
  songCount: number
  coverUrl: string
}

/** 分页结果 */
export interface SearchPageData<T> {
  records: T[]
  total: number
  current: number
  pages: number
}

/** 统一搜索响应 */
export interface SearchResultData {
  songs: SearchPageData<SongSearchItem>
  artists: SearchPageData<ArtistSearchItem>
  playlists: SearchPageData<PlaylistSearchItem>
  users: SearchPageData<UserSearchItem>
}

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
 * 用户资料响应数据结构
 */
export interface UserProfileData {
  id: number
  nickname: string
  email: string
  avatarUrl: string
  authType: number
  theme: number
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

      const options: http.HttpRequestOptions = {
        method: method,
        header: NetworkService.buildHeaders(),
        extraData: body ? JSON.stringify(body) : undefined,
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
}

/**
 * 收藏分页响应 — 对应后端 Result<Page<Song>>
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

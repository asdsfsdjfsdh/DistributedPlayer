import { http } from '@kit.NetworkKit'
import { BusinessError, SuppressWarnings, SuppressWarningsType } from '@kit.BasicServicesKit'

/**
 * 后端 API 基础地址
 * - 模拟器: http://10.0.2.2:8080
 * - 预览器/真机: 替换为电脑局域网 IP
 */
const BASE_URL = 'http://192.168.100.100:8080'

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
      const url = `${BASE_URL}${path}`

      const options: http.HttpRequestOptions = {
        method: method,
        header: NetworkService.buildHeaders(),
        extraData: body ? JSON.stringify(body) : undefined,
        expectDataType: http.HttpDataType.STRING,
        connectTimeout: 10000,
        readTimeout: 10000
      }

      httpRequest.request(url, options, (err: BusinessError, data: http.HttpResponse) => {
        if (err) {
          reject(new Error(`网络请求失败: ${err.message}`))
          httpRequest.destroy()
          return
        }

        try {
          const responseText = data.result as string
          const response: ApiResponse<T> = JSON.parse(responseText)
          resolve(response)
        } catch (parseErr) {
          reject(new Error('响应解析失败'))
        }
        httpRequest.destroy()
      })
    })
  }
}

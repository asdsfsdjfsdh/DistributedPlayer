import { http } from '@kit.NetworkKit'
import { BusinessError } from '@kit.BasicServicesKit'

/**
 * 后端 API 基础地址
 * - 模拟器/真机使用 10.0.2.2 访问宿主机 localhost
 * - 预览器可直接用 localhost
 */
const BASE_URL = 'http://10.0.2.2:8080'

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
    return NetworkService.request<T>('GET', path)
  }

  /**
   * 发送 POST 请求
   */
  static async post<T>(path: string, body?: Record<string, Object>): Promise<ApiResponse<T>> {
    return NetworkService.request<T>('POST', path, body)
  }

  /**
   * 发送 PUT 请求
   */
  static async put<T>(path: string, body?: Record<string, Object>): Promise<ApiResponse<T>> {
    return NetworkService.request<T>('PUT', path, body)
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
        header: {
          'Content-Type': 'application/json'
        },
        extraData: body ? JSON.stringify(body) : undefined,
        expectDataType: http.HttpDataType.STRING,
        connectTimeout: 10000,
        readTimeout: 10000
      }

      // 注入 JWT Token
      if (NetworkService.token.length > 0) {
        options.header!['Authorization'] = `Bearer ${NetworkService.token}`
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

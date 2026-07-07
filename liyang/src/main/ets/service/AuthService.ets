import { NetworkService, LoginResponseData } from './NetworkService'
import { preferences } from '@kit.ArkData'
import { hilog } from '@kit.PerformanceAnalysisKit'

const DOMAIN = 0x0002
const TAG = 'AuthService'

/**
 * 本地存储 Key 常量
 */
const KEY_TOKEN = 'auth_token'
const KEY_USER_ID = 'auth_user_id'
const KEY_NICKNAME = 'auth_nickname'
const KEY_EMAIL = 'auth_email'
const STORE_NAME = 'distributed_player_prefs'

/**
 * 认证服务 — 封装对后端 /api/auth/* 的调用
 * - 登录/注册/华为授权
 * - Token 本地持久化存储
 */
export class AuthService {
  private static currentUserId: number = 0

  /** 获取当前登录用户ID */
  static getUserId(): number { return AuthService.currentUserId }

  /**
   * 邮箱或用户名登录
   * @param account 邮箱或用户名
   * @param password 密码
   * @returns 登录响应数据
   */
  static async login(account: string, password: string): Promise<LoginResponseData> {
    const response = await NetworkService.post<LoginResponseData>('/api/auth/login', {
      "account": account,
      "password": password
    })

    if (response.code !== 200) {
      hilog.error(DOMAIN, TAG, '登录失败, code: %{public}d, message: %{public}s', response.code, response.message)
      throw new Error(response.message || '登录失败')
    }

    // 保存认证信息
    await AuthService.saveAuth(response.data)
    return response.data
  }

  /**
   * 邮箱注册
   * @param nickname 昵称
   * @param email 邮箱
   * @param password 密码
   * @returns 注册后自动登录的响应数据
   */
  static async register(nickname: string, email: string, password: string): Promise<LoginResponseData> {
    const response = await NetworkService.post<LoginResponseData>('/api/auth/register', {
      "nickname": nickname,
      "email": email,
      "password": password
    })

    if (response.code !== 200) {
      hilog.error(DOMAIN, TAG, '注册失败, code: %{public}d, message: %{public}s', response.code, response.message)
      throw new Error(response.message || '注册失败')
    }

    // 保存认证信息
    await AuthService.saveAuth(response.data)
    return response.data
  }

  /**
   * 华为账号授权登录
   * @param openid 华为账号 OpenID
   * @returns 登录响应数据
   */
  static async huaweiLogin(openid: string): Promise<LoginResponseData> {
    const response = await NetworkService.post<LoginResponseData>('/api/auth/huawei', {
      "openid": openid
    })

    if (response.code !== 200) {
      hilog.error(DOMAIN, TAG, '华为授权登录失败, code: %{public}d, message: %{public}s', response.code, response.message)
      throw new Error(response.message || '华为授权登录失败')
    }

    // 保存认证信息
    await AuthService.saveAuth(response.data)
    return response.data
  }

  /**
   * 保存登录凭证到本地存储
   */
  private static async saveAuth(data: LoginResponseData): Promise<void> {
    AuthService.currentUserId = data.userId
    // 设置网络层 Token
    NetworkService.setToken(data.token)

    // 持久化到本地 Preferences
    try {
      const prefs = await preferences.getPreferences(getContext(), STORE_NAME)
      await prefs.put(KEY_TOKEN, data.token)
      await prefs.put(KEY_USER_ID, data.userId)
      await prefs.put(KEY_NICKNAME, data.nickname)
      await prefs.put(KEY_EMAIL, data.email)
      await prefs.flush()
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'Token持久化失败: %{public}s', (error as Error).message)
    }
  }

  /**
   * 从本地存储恢复登录状态
   * @returns 恢复成功返回用户信息，否则返回 null
   */
  static async restoreLogin(): Promise<LoginResponseData | null> {
    try {
      const prefs = await preferences.getPreferences(getContext(), STORE_NAME)
      const token = await prefs.get(KEY_TOKEN, '') as string

      if (token.length === 0) {
        return null
      }

      NetworkService.setToken(token)
      AuthService.currentUserId = await prefs.get(KEY_USER_ID, 0) as number

      return {
        token: token,
        userId: await prefs.get(KEY_USER_ID, 0) as number,
        nickname: await prefs.get(KEY_NICKNAME, '') as string,
        email: await prefs.get(KEY_EMAIL, '') as string,
        avatarUrl: ''
      }
    } catch (err) {
      hilog.warn(DOMAIN, TAG, '恢复登录态失败: %{public}s', (err as Error).message)
      return null
    }
  }

  /**
   * 退出登录，清除本地存储的认证信息
   */
  static async logout(): Promise<void> {
    AuthService.currentUserId = 0
    NetworkService.clearToken()
    try {
      const prefs = await preferences.getPreferences(getContext(), STORE_NAME)
      await prefs.delete(KEY_TOKEN)
      await prefs.delete(KEY_USER_ID)
      await prefs.delete(KEY_NICKNAME)
      await prefs.delete(KEY_EMAIL)
      await prefs.flush()
    } catch (error) {
      hilog.error(DOMAIN, TAG, '清除登录态失败: %{public}s', (error as Error).message)
    }
  }

  /**
   * 检查是否已登录（本地是否有 Token）
   */
  static async isLoggedIn(): Promise<boolean> {
    try {
      const prefs = await preferences.getPreferences(getContext(), STORE_NAME)
      const token = await prefs.get(KEY_TOKEN, '') as string
      return token.length > 0
    } catch (err) {
      hilog.warn(DOMAIN, TAG, '检查登录状态失败: %{public}s', (err as Error).message)
      return false
    }
  }
}

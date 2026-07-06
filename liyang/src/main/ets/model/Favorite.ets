import { relationalStore } from '@kit.ArkData'

/**
 * 收藏数据契约（只读）
 */
export interface FavoriteData {
  readonly userId: number
  readonly songId: string
  readonly favoriteTime: number
}

/**
 * 收藏模型 — 用户收藏的歌曲
 * - 主键：复合 (user_id, song_id)，每首歌每个用户最多一条
 * - 数据来源：后端 REST API（JWT 已鉴用户），本地缓存副本
 * - 存储位置：本地 RelationalStore favorite 表（cloudSwitch 云端同步）
 */
export class Favorite implements FavoriteData {
  private _userId: number = 0
  private _songId: string = ''
  private _favoriteTime: number = 0

  get userId(): number { return this._userId }
  set userId(value: number) { this._userId = value }

  get songId(): string { return this._songId }
  set songId(value: string) { this._songId = value }

  get favoriteTime(): number { return this._favoriteTime }
  set favoriteTime(value: number) { this._favoriteTime = value }

  /** 工厂方法：从部分数据创建实例 */
  static create(data: Partial<FavoriteData>): Favorite {
    const fav = new Favorite()
    if (data.userId !== undefined) { fav.userId = data.userId }
    if (data.songId !== undefined) { fav.songId = data.songId }
    if (data.favoriteTime !== undefined) { fav.favoriteTime = data.favoriteTime }
    return fav
  }

  /** 序列化为纯数据对象 */
  toObject(): FavoriteData {
    return {
      userId: this._userId,
      songId: this._songId,
      favoriteTime: this._favoriteTime
    }
  }

  /** 从数据库结果集行构造实例 */
  static fromResultSet(row: relationalStore.ValuesBucket): Favorite {
    const fav = new Favorite()
    fav.userId = Number(row['user_id']) || 0
    fav.songId = (row['song_id'] as string) ?? ''
    fav.favoriteTime = Number(row['favorite_time']) || 0
    return fav
  }

  /** 序列化为数据库写入格式 */
  toValuesBucket(): relationalStore.ValuesBucket {
    return {
      'user_id': this._userId,
      'song_id': this._songId,
      'favorite_time': this._favoriteTime
    }
  }
}

/**
 * 歌单数据契约（只读）
 */
export interface PlaylistData {
  readonly id: number
  readonly name: string
  readonly coverUrl: string
  readonly isLocal: number
  readonly userId: number
  readonly createTime: number
  readonly updateTime: number
}

/**
 * 歌单模型 — 后端歌单数据的离线缓存副本
 * - 数据来源：后端 REST API（GET /api/playlists，JWT 已鉴用户）
 * - 存储位置：本地 RelationalStore playlist 表（cloudSwitch 云端同步）
 * - isLocal：0=在线歌单 1=本地创建的歌单
 */
export class Playlist implements PlaylistData {
  private _id: number = 0
  private _name: string = ''
  private _coverUrl: string = ''
  private _isLocal: number = 0
  private _userId: number = 0
  private _createTime: number = 0
  private _updateTime: number = 0

  get id(): number { return this._id }
  set id(value: number) { this._id = value }

  get name(): string { return this._name }
  set name(value: string) { this._name = value }

  get coverUrl(): string { return this._coverUrl }
  set coverUrl(value: string) { this._coverUrl = value }

  get isLocal(): number { return this._isLocal }
  set isLocal(value: number) { this._isLocal = value }

  get userId(): number { return this._userId }
  set userId(value: number) { this._userId = value }

  get createTime(): number { return this._createTime }
  set createTime(value: number) { this._createTime = value }

  get updateTime(): number { return this._updateTime }
  set updateTime(value: number) { this._updateTime = value }

  /** 工厂方法：从部分数据创建实例 */
  static create(data: Partial<PlaylistData>): Playlist {
    const playlist = new Playlist()
    if (data.id !== undefined) { playlist.id = data.id }
    if (data.name !== undefined) { playlist.name = data.name }
    if (data.coverUrl !== undefined) { playlist.coverUrl = data.coverUrl }
    if (data.isLocal !== undefined) { playlist.isLocal = data.isLocal }
    if (data.userId !== undefined) { playlist.userId = data.userId }
    if (data.createTime !== undefined) { playlist.createTime = data.createTime }
    if (data.updateTime !== undefined) { playlist.updateTime = data.updateTime }
    return playlist
  }

  /** 序列化为纯数据对象 */
  toObject(): PlaylistData {
    return {
      id: this._id,
      name: this._name,
      coverUrl: this._coverUrl,
      isLocal: this._isLocal,
      userId: this._userId,
      createTime: this._createTime,
      updateTime: this._updateTime
    }
  }

  /** 从数据库结果集行构造实例 */
  static fromResultSet(row: Record<string, Object>): Playlist {
    const playlist = new Playlist()
    playlist.id = (row['id'] as number) ?? 0
    playlist.name = (row['name'] as string) ?? ''
    playlist.coverUrl = (row['cover_url'] as string) ?? ''
    playlist.isLocal = (row['is_local'] as number) ?? 0
    playlist.userId = (row['user_id'] as number) ?? 0
    playlist.createTime = (row['create_time'] as number) ?? 0
    playlist.updateTime = (row['update_time'] as number) ?? 0
    return playlist
  }

  /** 序列化为数据库写入格式 */
  toValuesBucket(): Record<string, Object> {
    return {
      'id': this._id,
      'name': this._name,
      'cover_url': this._coverUrl,
      'is_local': this._isLocal,
      'user_id': this._userId,
      'create_time': this._createTime,
      'update_time': this._updateTime
    }
  }
}

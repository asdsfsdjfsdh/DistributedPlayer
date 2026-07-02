/**
 * 歌单歌曲关联数据契约（只读）
 */
export interface PlaylistSongData {
  readonly playlistId: number
  readonly songId: string
  readonly sortOrder: number
  readonly addTime: number
}

/**
 * 歌单歌曲关联模型 — 歌单与歌曲的多对多关系
 * - 主键：复合 (playlist_id, song_id)
 * - 存储位置：本地 RelationalStore playlist_song 表（cloudSwitch 云端同步）
 */
export class PlaylistSong implements PlaylistSongData {
  private _playlistId: number = 0
  private _songId: string = ''
  private _sortOrder: number = 0
  private _addTime: number = 0

  get playlistId(): number { return this._playlistId }
  set playlistId(value: number) { this._playlistId = value }

  get songId(): string { return this._songId }
  set songId(value: string) { this._songId = value }

  get sortOrder(): number { return this._sortOrder }
  set sortOrder(value: number) { this._sortOrder = value }

  get addTime(): number { return this._addTime }
  set addTime(value: number) { this._addTime = value }

  /** 工厂方法：从部分数据创建实例 */
  static create(data: Partial<PlaylistSongData>): PlaylistSong {
    const item = new PlaylistSong()
    if (data.playlistId !== undefined) { item.playlistId = data.playlistId }
    if (data.songId !== undefined) { item.songId = data.songId }
    if (data.sortOrder !== undefined) { item.sortOrder = data.sortOrder }
    if (data.addTime !== undefined) { item.addTime = data.addTime }
    return item
  }

  /** 序列化为纯数据对象 */
  toObject(): PlaylistSongData {
    return {
      playlistId: this._playlistId,
      songId: this._songId,
      sortOrder: this._sortOrder,
      addTime: this._addTime
    }
  }

  /** 从数据库结果集行构造实例 */
  static fromResultSet(row: Record<string, Object>): PlaylistSong {
    const item = new PlaylistSong()
    item.playlistId = (row['playlist_id'] as number) ?? 0
    item.songId = (row['song_id'] as string) ?? ''
    item.sortOrder = (row['sort_order'] as number) ?? 0
    item.addTime = (row['add_time'] as number) ?? 0
    return item
  }

  /** 序列化为数据库写入格式 */
  toValuesBucket(): Record<string, Object> {
    return {
      'playlist_id': this._playlistId,
      'song_id': this._songId,
      'sort_order': this._sortOrder,
      'add_time': this._addTime
    }
  }
}

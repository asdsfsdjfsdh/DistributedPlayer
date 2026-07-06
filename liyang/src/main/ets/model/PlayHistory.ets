import { relationalStore } from '@kit.ArkData'

/**
 * 播放历史数据契约（只读）
 */
export interface PlayHistoryData {
  readonly id: number
  readonly userId: number
  readonly songId: string
  readonly playTime: number
  readonly progress: number
}

/**
 * 播放历史模型 — 用户播放记录
 * - 主键：自增 INTEGER id（同一首歌可多次播放）
 * - 数据来源：AudioService 播放时记录，后端 REST API 同步
 * - 存储位置：本地 RelationalStore play_history 表（cloudSwitch 云端同步）
 */
export class PlayHistory implements PlayHistoryData {
  private _id: number = 0
  private _userId: number = 0
  private _songId: string = ''
  private _playTime: number = 0
  private _progress: number = 0

  get id(): number { return this._id }
  set id(value: number) { this._id = value }

  get userId(): number { return this._userId }
  set userId(value: number) { this._userId = value }

  get songId(): string { return this._songId }
  set songId(value: string) { this._songId = value }

  get playTime(): number { return this._playTime }
  set playTime(value: number) { this._playTime = value }

  get progress(): number { return this._progress }
  set progress(value: number) { this._progress = value }

  /** 工厂方法：从部分数据创建实例 */
  static create(data: Partial<PlayHistoryData>): PlayHistory {
    const history = new PlayHistory()
    if (data.id !== undefined) { history.id = data.id }
    if (data.userId !== undefined) { history.userId = data.userId }
    if (data.songId !== undefined) { history.songId = data.songId }
    if (data.playTime !== undefined) { history.playTime = data.playTime }
    if (data.progress !== undefined) { history.progress = data.progress }
    return history
  }

  /** 序列化为纯数据对象 */
  toObject(): PlayHistoryData {
    return {
      id: this._id,
      userId: this._userId,
      songId: this._songId,
      playTime: this._playTime,
      progress: this._progress
    }
  }

  /** 从数据库结果集行构造实例 */
  static fromResultSet(row: relationalStore.ValuesBucket): PlayHistory {
    const history = new PlayHistory()
    history.id = Number(row['id']) || 0
    history.userId = Number(row['user_id']) || 0
    history.songId = (row['song_id'] as string) ?? ''
    history.playTime = Number(row['play_time']) || 0
    history.progress = Number(row['progress']) || 0
    return history
  }

  /** 序列化为数据库写入格式 */
  toValuesBucket(): relationalStore.ValuesBucket {
    return {
      'user_id': this._userId,
      'song_id': this._songId,
      'play_time': this._playTime,
      'progress': this._progress
    }
  }
}

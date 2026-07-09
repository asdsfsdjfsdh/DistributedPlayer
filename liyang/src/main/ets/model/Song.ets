import { relationalStore } from '@kit.ArkData'

/**
 * 歌曲数据契约（只读）
 *
 * lyricsUrl 为纯内存字段，不入本地数据库（不入 toValuesBucket/fromResultSet）：
 *  - 缓存命中走 ${filesDir}/cache/lyrics/{songId}.lrc 文件
 *  - 缓存未命中走后端 /api/songs/{id}/lyrics 接口（本期占位）
 *  - 本地扫描歌曲（source=0）该字段恒为空
 */
export interface SongData {
  readonly id: string
  readonly title: string
  readonly artist: string
  readonly album: string
  readonly duration: number
  readonly filePath: string
  readonly coverUrl: string
  readonly source: number
  readonly scanTime: number
  readonly lyricsUrl: string
  readonly playCount: number
}

/**
 * 歌曲模型 — 本地歌曲元数据
 * - 数据来源：FileScanService 扫描设备本地音频文件
 * - 存储位置：本地 RelationalStore song 表（纯本地，不参与云同步）
 * - source=0 表示本地扫描，区别于后端在线歌曲
 */
export class Song implements SongData {
  private _id: string = ''
  private _title: string = ''
  private _artist: string = ''
  private _album: string = ''
  private _duration: number = 0
  private _filePath: string = ''
  private _coverUrl: string = ''
  private _source: number = 0
  private _scanTime: number = 0
  private _lyricsUrl: string = ''
  private _playCount: number = 0

  get id(): string { return this._id }
  set id(value: string) { this._id = value }

  get title(): string { return this._title }
  set title(value: string) { this._title = value }

  get artist(): string { return this._artist }
  set artist(value: string) { this._artist = value }

  get album(): string { return this._album }
  set album(value: string) { this._album = value }

  get duration(): number { return this._duration }
  set duration(value: number) { this._duration = value }

  get filePath(): string { return this._filePath }
  set filePath(value: string) { this._filePath = value }

  get coverUrl(): string { return this._coverUrl }
  set coverUrl(value: string) { this._coverUrl = value }

  get source(): number { return this._source }
  set source(value: number) { this._source = value }

  get scanTime(): number { return this._scanTime }
  set scanTime(value: number) { this._scanTime = value }

  /** 歌词文件 URL 或远端地址（纯内存, 不入库） */
  get lyricsUrl(): string { return this._lyricsUrl }
  set lyricsUrl(value: string) { this._lyricsUrl = value }

  /** 播放次数（纯内存, 不入库） */
  get playCount(): number { return this._playCount }
  set playCount(value: number) { this._playCount = value }

  /** 工厂方法：从部分数据创建实例 */
  static create(data: Partial<SongData>): Song {
    const song = new Song()
    if (data.id !== undefined) { song.id = data.id }
    if (data.title !== undefined) { song.title = data.title }
    if (data.artist !== undefined) { song.artist = data.artist }
    if (data.album !== undefined) { song.album = data.album }
    if (data.duration !== undefined) { song.duration = data.duration }
    if (data.filePath !== undefined) { song.filePath = data.filePath }
    if (data.coverUrl !== undefined) { song.coverUrl = data.coverUrl }
    if (data.source !== undefined) { song.source = data.source }
    if (data.scanTime !== undefined) { song.scanTime = data.scanTime }
    if (data.lyricsUrl !== undefined) { song.lyricsUrl = data.lyricsUrl }
    if (data.playCount !== undefined) { song.playCount = data.playCount }
    return song
  }

  /** 序列化为纯数据对象 */
  toObject(): SongData {
    return {
      id: this._id,
      title: this._title,
      artist: this._artist,
      album: this._album,
      duration: this._duration,
      filePath: this._filePath,
      coverUrl: this._coverUrl,
      source: this._source,
      scanTime: this._scanTime,
      lyricsUrl: this._lyricsUrl,
      playCount: this._playCount
    }
  }

  /** 从数据库结果集行构造实例 */
  static fromResultSet(row: relationalStore.ValuesBucket): Song {
    const song = new Song()
    song.id = (row['id'] as string) ?? ''
    song.title = (row['title'] as string) ?? ''
    song.artist = (row['artist'] as string) ?? ''
    song.album = (row['album'] as string) ?? ''
    song.duration = Number(row['duration']) || 0
    song.filePath = (row['file_path'] as string) ?? ''
    song.coverUrl = (row['cover_url'] as string) ?? ''
    song.source = Number(row['source']) || 0
    song.scanTime = Number(row['scan_time']) || 0
    song.playCount = Number(row['play_count']) || 0
    return song
  }

  /** 序列化为数据库写入格式 */
  toValuesBucket(): relationalStore.ValuesBucket {
    return {
      'id': this._id,
      'title': this._title,
      'artist': this._artist,
      'album': this._album,
      'duration': this._duration,
      'file_path': this._filePath,
      'cover_url': this._coverUrl,
      'source': this._source,
      'scan_time': this._scanTime,
      'play_count': this._playCount
    }
  }
}

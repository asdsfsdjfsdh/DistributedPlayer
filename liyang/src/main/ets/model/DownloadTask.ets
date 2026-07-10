/**
 * DownloadTask — 用户主动下载任务模型
 *
 * 存储到 AppStorage 'downloadTasks' 全局 Map，供 UI 绑定进度
 */
export enum DownloadStatus {
  PENDING = 0,
  DOWNLOADING = 1,
  PAUSED = 2,
  COMPLETED = 3,
  FAILED = 4
}

export interface DownloadTaskData {
  readonly songId: string
  readonly backendId: number
  readonly title: string
  readonly artist: string
  readonly coverUrl: string
  status: DownloadStatus
  progress: number
  downloadedBytes: number
  totalBytes: number
  filePath: string
  errorMsg: string
}

export class DownloadTask implements DownloadTaskData {
  private _songId: string = ''
  private _backendId: number = 0
  private _title: string = ''
  private _artist: string = ''
  private _coverUrl: string = ''
  private _status: DownloadStatus = DownloadStatus.PENDING
  private _progress: number = 0
  private _downloadedBytes: number = 0
  private _totalBytes: number = 0
  private _filePath: string = ''
  private _errorMsg: string = ''

  get songId(): string { return this._songId }
  set songId(v: string) { this._songId = v }
  get backendId(): number { return this._backendId }
  set backendId(v: number) { this._backendId = v }
  get title(): string { return this._title }
  set title(v: string) { this._title = v }
  get artist(): string { return this._artist }
  set artist(v: string) { this._artist = v }
  get coverUrl(): string { return this._coverUrl }
  set coverUrl(v: string) { this._coverUrl = v }
  get status(): DownloadStatus { return this._status }
  set status(v: DownloadStatus) { this._status = v }
  get progress(): number { return this._progress }
  set progress(v: number) { this._progress = v }
  get downloadedBytes(): number { return this._downloadedBytes }
  set downloadedBytes(v: number) { this._downloadedBytes = v }
  get totalBytes(): number { return this._totalBytes }
  set totalBytes(v: number) { this._totalBytes = v }
  get filePath(): string { return this._filePath }
  set filePath(v: string) { this._filePath = v }
  get errorMsg(): string { return this._errorMsg }
  set errorMsg(v: string) { this._errorMsg = v }
}

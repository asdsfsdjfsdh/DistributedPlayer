export interface PlaybackSessionData {
  songId: number
  playlistJson: string
  currentIndex: number
  position: number
  playState: string
  deviceName: string
  updatedAt: string
}

export class PlaybackSession {
  songId: number = 0
  playlistJson: string = '[]'
  currentIndex: number = 0
  position: number = 0
  playState: string = 'IDLE'
  deviceName: string = ''
  updatedAt: string = ''

  static fromResponse(data: PlaybackSessionData): PlaybackSession {
    const session = new PlaybackSession()
    session.songId = data.songId ?? 0
    session.playlistJson = data.playlistJson ?? '[]'
    session.currentIndex = data.currentIndex ?? 0
    session.position = data.position ?? 0
    session.playState = data.playState ?? 'IDLE'
    session.deviceName = data.deviceName ?? ''
    session.updatedAt = data.updatedAt ?? ''
    return session
  }

  getPlaylistSongIds(): number[] {
    try {
      return JSON.parse(this.playlistJson) as number[]
    } catch (_) {
      return []
    }
  }
}

export interface PlaybackSnapshot {
  songId: number
  playlistJson: string
  currentIndex: number
  position: number
  playState: string
  deviceName: string
}

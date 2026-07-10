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

  static fromResponse(data: Record<string, Object>): PlaybackSession {
    const session = new PlaybackSession()
    session.songId = (data['songId'] as number) ?? 0
    session.playlistJson = (data['playlistJson'] as string) ?? '[]'
    session.currentIndex = (data['currentIndex'] as number) ?? 0
    session.position = (data['position'] as number) ?? 0
    session.playState = (data['playState'] as string) ?? 'IDLE'
    session.deviceName = (data['deviceName'] as string) ?? ''
    session.updatedAt = (data['updatedAt'] as string) ?? ''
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

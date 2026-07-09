import { relationalStore } from '@kit.ArkData'
import { hilog } from '@kit.PerformanceAnalysisKit'
import { DatabaseHelper } from '../database/DatabaseHelper'
import { Song } from '../model/Song'
import { PlayHistory } from '../model/PlayHistory'
import { Favorite } from '../model/Favorite'

const DOMAIN = 0x0009
const TAG = 'DatabaseService'

/**
 * 数据库服务层 — 封装 CRUD 操作
 * - 单例模式，通过 DatabaseHelper.getStore() 获取 RdbStore
 * - 统一处理 ResultSet → Model 转换
 * - 事务支持批量插入
 */
export class DatabaseService {
  private static store: relationalStore.RdbStore | null = null

  static async init(context: Context): Promise<void> {
    if (DatabaseService.store !== null) {
      return
    }
    DatabaseService.store = await DatabaseHelper.initDatabase(context)
    hilog.info(DOMAIN, TAG, 'DatabaseService initialized.')
  }

  private static getStore(): relationalStore.RdbStore {
    if (DatabaseService.store === null) {
      throw new Error('DatabaseService not initialized. Call init() first.')
    }
    return DatabaseService.store
  }

  private static buildRecord(resultSet: relationalStore.ResultSet): relationalStore.ValuesBucket {
    const record: relationalStore.ValuesBucket = {}
    const count = resultSet.columnCount
    for (let i = 0; i < count; i++) {
      try {
        const name = resultSet.getColumnName(i)
        record[name] = resultSet.isColumnNull(i) ? '' : resultSet.getString(i)
      } catch (error) {
        // TODO: Implement error handling.
      }
    }
    return record
  }

  private static async collectRows<T>(
    resultSet: relationalStore.ResultSet,
    factory: (row: relationalStore.ValuesBucket) => T
  ): Promise<T[]> {
    const results: T[] = []
    try {
      while (resultSet.goToNextRow()) {
        results.push(factory(DatabaseService.buildRecord(resultSet)))
      }
      resultSet.close()
    } catch (error) {
      // TODO: Implement error handling.
    }
    return results
  }

  // ==================== Song CRUD ====================

  static async getAllSongs(): Promise<Song[]> {
    const predicates = new relationalStore.RdbPredicates('song')
    predicates.orderByDesc('scan_time')
    const resultSet = await DatabaseService.getStore().query(predicates)
    return DatabaseService.collectRows(resultSet, Song.fromResultSet)
  }

  static async getSongById(id: string): Promise<Song | null> {
    const predicates = new relationalStore.RdbPredicates('song')
    predicates.equalTo('id', id)
    const resultSet = await DatabaseService.getStore().query(predicates)
    const songs = await DatabaseService.collectRows(resultSet, Song.fromResultSet)
    return songs.length > 0 ? songs[0] : null
  }

  static async searchSongs(keyword: string): Promise<Song[]> {
    const store = DatabaseService.getStore()
    const pattern = `%${keyword}%`
    const resultSet = await store.querySql(
      'SELECT * FROM song WHERE title LIKE ? OR artist LIKE ? OR album LIKE ? ORDER BY scan_time DESC',
      [pattern, pattern, pattern]
    )
    return DatabaseService.collectRows(resultSet, Song.fromResultSet)
  }

  static async insertSong(song: Song): Promise<void> {
    const store = DatabaseService.getStore()
    try {
      await store.insert('song', song.toValuesBucket(), relationalStore.ConflictResolution.ON_CONFLICT_REPLACE)
    } catch (error) {
      // TODO: Implement error handling.
    }
  }

  static async insertSongs(songs: Song[]): Promise<void> {
    if (songs.length === 0) {
      return
    }
    const store = DatabaseService.getStore()
    try {
      store.beginTransaction()
      for (const song of songs) {
        await store.insert('song', song.toValuesBucket(), relationalStore.ConflictResolution.ON_CONFLICT_REPLACE)
      }
      store.commit()
    } catch (err) {
      store.rollBack()
      hilog.error(DOMAIN, TAG, 'Batch insert failed: %{public}s', (err as Error).message)
      throw new Error('Batch insert failed')
    }
  }

  static async deleteSong(id: string): Promise<void> {
    const store = DatabaseService.getStore()
    const predicates = new relationalStore.RdbPredicates('song')
    predicates.equalTo('id', id)
    await store.delete(predicates)
  }

  static async deleteAllLocalSongs(): Promise<void> {
    const store = DatabaseService.getStore()
    const predicates = new relationalStore.RdbPredicates('song')
    predicates.equalTo('source', 0)
    await store.delete(predicates)
  }

  static async getSongCount(): Promise<number> {
    const store = DatabaseService.getStore()
    const resultSet = await store.querySql('SELECT COUNT(*) AS cnt FROM song')
    let count = 0
    if (resultSet.goToFirstRow()) {
      count = resultSet.getLong(resultSet.getColumnIndex('cnt')) as number
    }
    resultSet.close()
    return count
  }

  // ==================== PlayHistory CRUD ====================

  static async getRecentHistory(userId: number, limit: number): Promise<PlayHistory[]> {
    const predicates = new relationalStore.RdbPredicates('play_history')
    predicates.equalTo('user_id', userId)
    predicates.orderByDesc('play_time')
    predicates.limitAs(limit)
    const resultSet = await DatabaseService.getStore().query(predicates)
    return DatabaseService.collectRows(resultSet, PlayHistory.fromResultSet)
  }

  static async getLastPlayHistory(userId: number): Promise<PlayHistory | null> {
    const history = await DatabaseService.getRecentHistory(userId, 1)
    return history.length > 0 ? history[0] : null
  }

  static async insertPlayHistory(history: PlayHistory): Promise<void> {
    const store = DatabaseService.getStore()
    await store.insert('play_history', history.toValuesBucket())
  }

  // ==================== Favorite CRUD ====================

  static async getFavorites(userId: number): Promise<Favorite[]> {
    const predicates = new relationalStore.RdbPredicates('favorite')
    predicates.equalTo('user_id', userId)
    predicates.orderByDesc('favorite_time')
    const resultSet = await DatabaseService.getStore().query(predicates)
    return DatabaseService.collectRows(resultSet, Favorite.fromResultSet)
  }

  static async isFavorite(userId: number, songId: string): Promise<boolean> {
    const predicates = new relationalStore.RdbPredicates('favorite')
    predicates.equalTo('user_id', userId)
    predicates.equalTo('song_id', songId)
    const resultSet = await DatabaseService.getStore().query(predicates)
    const exists = resultSet.rowCount > 0
    resultSet.close()
    return exists
  }

  static async addFavorite(fav: Favorite): Promise<void> {
    const store = DatabaseService.getStore()
    await store.insert('favorite', fav.toValuesBucket(), relationalStore.ConflictResolution.ON_CONFLICT_REPLACE)
  }

  static async removeFavorite(userId: number, songId: string): Promise<void> {
    const store = DatabaseService.getStore()
    const predicates = new relationalStore.RdbPredicates('favorite')
    predicates.equalTo('user_id', userId)
    predicates.equalTo('song_id', songId)
    await store.delete(predicates)
  }
}

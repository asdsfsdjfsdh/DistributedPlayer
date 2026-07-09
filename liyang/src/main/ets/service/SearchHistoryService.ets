/**
 * SearchHistoryService — 搜索历史本地缓存
 *
 * 使用 Preferences 持久化，存为 JSON 字符串数组。最新在前，去重，最多 20 条。
 */
import { preferences } from '@kit.ArkData'
import { hilog } from '@kit.PerformanceAnalysisKit'

const DOMAIN = 0x001A
const TAG = 'SearchHistoryService'
const STORE_NAME = 'search_history_store'
const KEY_HISTORY = 'keywords'
const MAX_ITEMS = 20

export class SearchHistoryService {
  /** 读取历史关键词（最新在前） */
  static async getHistory(): Promise<string[]> {
    try {
      const prefs = await preferences.getPreferences(getContext(), STORE_NAME)
      const raw = await prefs.get(KEY_HISTORY, '[]') as string
      const arr = JSON.parse(raw) as string[]
      return Array.isArray(arr) ? arr : []
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'getHistory failed: %{public}s', (err as Error).message)
      return []
    }
  }

  /** 添加一条搜索关键词（去重置顶，超限截断） */
  static async add(keyword: string): Promise<string[]> {
    const kw = keyword.trim()
    if (kw.length === 0) { return SearchHistoryService.getHistory() }
    try {
      const list = await SearchHistoryService.getHistory()
      const filtered = list.filter((k: string) => k !== kw)
      filtered.unshift(kw)
      const trimmed = filtered.slice(0, MAX_ITEMS)
      await SearchHistoryService.save(trimmed)
      return trimmed
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'add failed: %{public}s', (err as Error).message)
      return SearchHistoryService.getHistory()
    }
  }

  /** 删除单条 */
  static async remove(keyword: string): Promise<string[]> {
    try {
      const list = await SearchHistoryService.getHistory()
      const filtered = list.filter((k: string) => k !== keyword)
      await SearchHistoryService.save(filtered)
      return filtered
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'remove failed: %{public}s', (err as Error).message)
      return SearchHistoryService.getHistory()
    }
  }

  /** 清空全部 */
  static async clear(): Promise<void> {
    await SearchHistoryService.save([])
  }

  private static async save(list: string[]): Promise<void> {
    try {
      const prefs = await preferences.getPreferences(getContext(), STORE_NAME)
      await prefs.put(KEY_HISTORY, JSON.stringify(list))
      await prefs.flush()
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'save failed: %{public}s', (err as Error).message)
    }
  }
}

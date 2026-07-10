/**
 * SearchPage — 搜索页（发现态 + Tab分页结果态）
 */
import { SearchBar } from '../components/SearchBar'
import { MiniPlayerBar } from '../components/MiniPlayerBar'
import { PlaylistDrawer } from '../components/PlaylistDrawer'
import { CachedImage } from '../components/CachedImage'
import { NetworkService, SearchResultData, SongSearchItem, PlaylistSearchItem, UserSearchItem, ArtistSearchItem, RankingData, RankingItemData } from '../service/NetworkService'
import { AudioService } from '../service/AudioService'
import { SearchHistoryService } from '../service/SearchHistoryService'
import { AppConfig } from '../common/AppConfig'
import { Song } from '../model/Song'
import { promptAction } from '@kit.ArkUI'
import { hilog } from '@kit.PerformanceAnalysisKit'

const DOMAIN = 0x000C
const TAG = 'SearchPage'

@Component
export struct SearchPage {
  pathStack: NavPathStack = new NavPathStack()
  @State searchText: string = ''
  @State playlistDrawerVisible: boolean = false
  @State searchResult: SearchResultData | null = null
  @State searching: boolean = false
  @State searched: boolean = false
  @State categoryTab: number = 0
  @State songsPage: number = 1
  @State artistsPage: number = 1
  @State playlistsPage: number = 1
  @State usersPage: number = 1
  @State rankings: RankingCardData[] = []
  @State rankingsLoading: boolean = true
  @State followedUserIds: number[] = []
  @State searchHistory: string[] = []
  private followBusy: boolean = false
  private searchKeyword: string = ''
  private readonly quickEntryList: QuickEntryData[] = [
    { label: '歌手', icon: $rawfile('icon_singer.svg') },
    { label: '曲风', icon: $rawfile('icon_genre.svg') },
    { label: '专区', icon: $rawfile('icon_grid_view.svg') },
    { label: '识曲', icon: $rawfile('icon_qr_scan.svg') },
    { label: '听书', icon: $rawfile('icon_audiobook.svg') }
  ]
  private readonly suggestions: SuggestionData[] = [
    { title: '热门歌曲', subtitle: '每周更新' }, { title: '华语金曲', subtitle: '经典回味' },
    { title: '欧美流行', subtitle: 'Billboard 热榜' }, { title: '电子音浪', subtitle: 'EDM 舞曲' },
    { title: '民谣现场', subtitle: '不插电精选' }, { title: '日韩风向', subtitle: 'J-POP / K-POP' }
  ]

  aboutToAppear(): void {
    this.loadRankings()
    this.loadSearchHistory()
  }

  private async loadSearchHistory(): Promise<void> {
    this.searchHistory = await SearchHistoryService.getHistory()
  }

  private async loadRankings(): Promise<void> {
    this.rankingsLoading = true
    try {
      const resp = await NetworkService.getRankings()
      if (resp && resp.code === 200 && resp.data) {
        const cards: RankingCardData[] = []
        for (const r of resp.data) {
          const itemsResp = await NetworkService.getRankingItems(r.id, 5)
          if (itemsResp && itemsResp.code === 200 && itemsResp.data) {
            cards.push({ title: r.name, songs: itemsResp.data.map((item: RankingItemData): RankingSongData => ({ rank: item.rank, name: item.title, tag: item.tag })) })
          }
        }
        this.rankings = cards
      }
    } catch (e) { hilog.warn(DOMAIN, TAG, 'loadRankings failed') }
    finally { this.rankingsLoading = false }
  }

  private songTotal(): number { return this.searchResult?.songs?.total ?? 0 }
  private artistTotal(): number { return this.searchResult?.artists?.total ?? 0 }
  private playlistTotal(): number { return this.searchResult?.playlists?.total ?? 0 }
  private userTotal(): number { return this.searchResult?.users?.total ?? 0 }
  private tagColor(tag: string): string { if (tag === '爆') return '#FF3B30'; if (tag === '热') return '#FF9500'; return '#FF3B30' }

  private doSearch(keyword: string): void {
    const kw = keyword.trim(); if (kw.length === 0) return
    this.searchKeyword = kw; this.searching = true; this.searched = true; this.categoryTab = 0
    this.songsPage = 1; this.artistsPage = 1; this.playlistsPage = 1; this.usersPage = 1
    this.recordHistory(kw)
    this.fetchSearch(1, 1, 1, 1)
  }

  private async recordHistory(keyword: string): Promise<void> {
    this.searchHistory = await SearchHistoryService.add(keyword)
  }

  private async clearSearchHistory(): Promise<void> {
    await SearchHistoryService.clear()
    this.searchHistory = []
    promptAction.showToast({ message: '历史已清空' })
  }

  private async fetchSearch(sp: number, ap: number, pp: number, up: number): Promise<void> {
    this.searching = true
    try {
      const resp = await NetworkService.search(this.searchKeyword, sp, ap, pp, up, 20)
      if (resp && resp.code === 200 && resp.data) {
        if (sp === 1 && ap === 1 && pp === 1 && up === 1) {
          this.searchResult = resp.data
          this.followedUserIds = []
          this.syncFollowedFromResults(resp.data.users ? resp.data.users.records : [])
        } else {
          this.mergeResults(resp.data, sp, ap, pp, up)
          if (up > 1 && resp.data.users) { this.syncFollowedFromResults(resp.data.users.records) }
        }
      }
    } catch (e) { hilog.warn(DOMAIN, TAG, 'fetchSearch failed') }
    finally { this.searching = false }
  }

  private mergeResults(data: SearchResultData, sp: number, ap: number, pp: number, up: number): void {
    if (!this.searchResult) return
    if (sp > 1 && data.songs) { this.searchResult.songs.records = this.searchResult.songs.records.concat(data.songs.records); this.searchResult.songs.current = data.songs.current }
    if (ap > 1 && data.artists) { this.searchResult.artists.records = this.searchResult.artists.records.concat(data.artists.records); this.searchResult.artists.current = data.artists.current }
    if (pp > 1 && data.playlists) { this.searchResult.playlists.records = this.searchResult.playlists.records.concat(data.playlists.records); this.searchResult.playlists.current = data.playlists.current }
    if (up > 1 && data.users) { this.searchResult.users.records = this.searchResult.users.records.concat(data.users.records); this.searchResult.users.current = data.users.current }
  }

  private loadMore(): void {
    if (this.categoryTab === 0) { this.songsPage++; this.fetchSearch(this.songsPage, 1, 1, 1) }
    else if (this.categoryTab === 1) { this.artistsPage++; this.fetchSearch(1, this.artistsPage, 1, 1) }
    else if (this.categoryTab === 2) { this.playlistsPage++; this.fetchSearch(1, 1, this.playlistsPage, 1) }
    else if (this.categoryTab === 3) { this.usersPage++; this.fetchSearch(1, 1, 1, this.usersPage) }
  }

  private hasMore(): boolean {
    const r = this.searchResult; if (!r) return false
    if (this.categoryTab === 0) return r.songs ? r.songs.current < r.songs.pages : false
    if (this.categoryTab === 1) return r.artists ? r.artists.current < r.artists.pages : false
    if (this.categoryTab === 2) return r.playlists ? r.playlists.current < r.playlists.pages : false
    if (this.categoryTab === 3) return r.users ? r.users.current < r.users.pages : false
    return false
  }

  private syncFollowedFromResults(records: UserSearchItem[]): void {
    const ids: number[] = this.followedUserIds.slice()
    for (const u of records) {
      if (u.isFollowing === true && ids.indexOf(u.id) < 0) { ids.push(u.id) }
    }
    this.followedUserIds = ids
  }

  private isUserFollowed(uid: number): boolean {
    return this.followedUserIds.indexOf(uid) >= 0
  }

  private async toggleFollowUser(uid: number): Promise<void> {
    if (this.followBusy) { return }
    this.followBusy = true
    const followed: boolean = this.isUserFollowed(uid)
    try {
      if (followed) {
        const resp = await NetworkService.unfollowUser(uid)
        if (resp && resp.code === 200) {
          this.followedUserIds = this.followedUserIds.filter((id: number) => id !== uid)
          const trigger = (AppStorage.get<number>('profileRefreshTrigger') ?? 0) + 1
          AppStorage.setOrCreate('profileRefreshTrigger', trigger)
          promptAction.showToast({ message: '已取消关注' })
        } else {
          promptAction.showToast({ message: (resp && resp.message) ? resp.message : '操作失败' })
        }
      } else {
        const resp = await NetworkService.followUser(uid)
        if (resp && resp.code === 200) {
          this.followedUserIds = this.followedUserIds.concat([uid])
          const trigger = (AppStorage.get<number>('profileRefreshTrigger') ?? 0) + 1
          AppStorage.setOrCreate('profileRefreshTrigger', trigger)
          promptAction.showToast({ message: '已关注' })
        } else {
          promptAction.showToast({ message: (resp && resp.message) ? resp.message : '操作失败' })
        }
      }
    } catch (e) {
      hilog.warn(DOMAIN, TAG, 'toggleFollowUser failed')
      promptAction.showToast({ message: '网络异常，请稍后再试' })
    } finally {
      this.followBusy = false
    }
  }

  private playSong(item: SongSearchItem): void {
    const s = Song.create({
      id: `online_${item.id}`, title: item.title, artist: item.artist || '未知', album: item.album || '',
      duration: (item.duration || 0) * 1000,
      filePath: `${AppConfig.apiBaseUrl}/api/songs/${item.id}/stream.mp3`,
      coverUrl: item.coverUrl || `${AppConfig.apiBaseUrl}/api/songs/${item.id}/cover`,
      source: 1, scanTime: Date.now()
    })
    AudioService.playSong(s)
  }

  build() {
    Stack({ alignContent: Alignment.Top }) {
      Column() {
        if (!this.searched) { this.buildDiscovery() }
        else {
          if (this.searching && !this.searchResult) {
            Column() { Text('搜索中...').fontSize(14).fontColor('#666666') }
              .width('100%').layoutWeight(1).justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
          } else {
            Blank(56)
            Row() {
              Text('歌曲(' + this.songTotal() + ')').fontSize(14)
                .fontWeight(this.categoryTab === 0 ? FontWeight.Bold : FontWeight.Normal)
                .fontColor(this.categoryTab === 0 ? '#FFFFFF' : '#999999')
                .padding({ left: 0, right: 8, top: 12, bottom: 8 })
                .onClick(() => { this.categoryTab = 0 })
              Text('|').fontSize(12).fontColor('#444444').margin({ left: 4, right: 4 }).opacity(0.5)
              Text('歌手(' + this.artistTotal() + ')').fontSize(14)
                .fontWeight(this.categoryTab === 1 ? FontWeight.Bold : FontWeight.Normal)
                .fontColor(this.categoryTab === 1 ? '#FFFFFF' : '#999999')
                .padding({ left: 8, right: 8, top: 12, bottom: 8 })
                .onClick(() => { this.categoryTab = 1 })
              Text('|').fontSize(12).fontColor('#444444').margin({ left: 4, right: 4 }).opacity(0.5)
              Text('歌单(' + this.playlistTotal() + ')').fontSize(14)
                .fontWeight(this.categoryTab === 2 ? FontWeight.Bold : FontWeight.Normal)
                .fontColor(this.categoryTab === 2 ? '#FFFFFF' : '#999999')
                .padding({ left: 8, right: 8, top: 12, bottom: 8 })
                .onClick(() => { this.categoryTab = 2 })
              Text('|').fontSize(12).fontColor('#444444').margin({ left: 4, right: 4 }).opacity(0.5)
              Text('用户(' + this.userTotal() + ')').fontSize(14)
                .fontWeight(this.categoryTab === 3 ? FontWeight.Bold : FontWeight.Normal)
                .fontColor(this.categoryTab === 3 ? '#FFFFFF' : '#999999')
                .padding({ left: 8, right: 0, top: 12, bottom: 8 })
                .onClick(() => { this.categoryTab = 3 })
              Blank()
            }.width('100%').padding({ left: 16, right: 16 }).border({ width: { bottom: 0.5 }, color: '#333333' })

            if (this.categoryTab === 0) { this.buildSongContent() }
            if (this.categoryTab === 1) { this.buildArtistContent() }
            if (this.categoryTab === 2) { this.buildPlaylistContent() }
            if (this.categoryTab === 3) { this.buildUserContent() }
          }
          MiniPlayerBar({ onBarClick: () => { this.pathStack.pushPathByName('PlayerPage', '') }, onOpenPlaylist: () => { this.playlistDrawerVisible = true } })
        }
      }.width('100%').height('100%').backgroundColor('#121212')

      Row() {
        Image($rawfile('icon_arrow_left.svg')).width(22).height(22).fillColor('#FFFFFF')
          .onClick(() => { this.pathStack.pop() })
        SearchBar({
          placeholder: '搜索歌曲、歌手、专辑', readonly: false,
          onChange: (text: string) => { this.searchText = text },
          onSearch: (keyword: string) => { this.doSearch(keyword) },
          onScanClick: () => { promptAction.showToast({ message: '扫码识别即将上线' }) }
        }).layoutWeight(1).margin({ left: 12, right: 12 })
        Text('搜索').fontSize(15).fontColor('#D4AF37')
          .onClick(() => { this.doSearch(this.searchText) })
      }.width('100%').height(56).padding({ left: 16, right: 16, top: 8 })
      .alignItems(VerticalAlign.Center).backgroundColor('#121212')

      PlaylistDrawer({ visible: this.playlistDrawerVisible, onClose: () => { this.playlistDrawerVisible = false } })
    }.width('100%').height('100%').backgroundColor('#121212')
  }

  @Builder
  buildDiscovery() {
    Column() {
      Scroll() {
        Column() {
          Blank(56)
          this.buildQuickEntries()
          this.buildSearchHistory()
          this.buildSuggestions()
          this.buildRankingCards()
          Blank(68)
        }.width('100%')
      }.scrollable(ScrollDirection.Vertical).scrollBar(BarState.Off).align(Alignment.Top).layoutWeight(1).width('100%')
      MiniPlayerBar({ onBarClick: () => { this.pathStack.pushPathByName('PlayerPage', '') }, onOpenPlaylist: () => { this.playlistDrawerVisible = true } })
    }.width('100%').height('100%')
  }

  // ========== tab: 歌曲 ==========
  @Builder
  buildSongContent() {
    Scroll() {
      Column() {
        if (this.songTotal() > 0 && this.searchResult) {
          ForEach(this.searchResult.songs.records, (item: SongSearchItem) => { this.buildSongRow(item) })
          if (this.hasMore()) { this.buildLoadMore() }
        } else {
          Text('暂无歌曲').fontSize(14).fontColor('#666666').padding({ left: 16, top: 20 })
        }
        Blank(68)
      }.width('100%')
    }.scrollable(ScrollDirection.Vertical).scrollBar(BarState.Off).align(Alignment.Top).layoutWeight(1).width('100%')
  }

  // ========== tab: 歌手 ==========
  @Builder
  buildArtistContent() {
    Scroll() {
      Column() {
        if (this.artistTotal() > 0 && this.searchResult) {
          ForEach(this.searchResult.artists.records, (item: ArtistSearchItem) => { this.buildArtistRow(item) })
          if (this.hasMore()) { this.buildLoadMore() }
        } else {
          Text('暂无歌手').fontSize(14).fontColor('#666666').padding({ left: 16, top: 20 })
        }
        Blank(68)
      }.width('100%')
    }.scrollable(ScrollDirection.Vertical).scrollBar(BarState.Off).align(Alignment.Top).layoutWeight(1).width('100%')
  }

  // ========== tab: 歌單 ==========
  @Builder
  buildPlaylistContent() {
    Scroll() {
      Column() {
        if (this.playlistTotal() > 0 && this.searchResult) {
          ForEach(this.searchResult.playlists.records, (item: PlaylistSearchItem) => { this.buildPlaylistRow(item) })
          if (this.hasMore()) { this.buildLoadMore() }
        } else {
          Text('暂无歌单').fontSize(14).fontColor('#666666').padding({ left: 16, top: 20 })
        }
        Blank(68)
      }.width('100%')
    }.scrollable(ScrollDirection.Vertical).scrollBar(BarState.Off).align(Alignment.Top).layoutWeight(1).width('100%')
  }

  // ========== tab: 用户 ==========
  @Builder
  buildUserContent() {
    Scroll() {
      Column() {
        if (this.userTotal() > 0 && this.searchResult) {
          ForEach(this.searchResult.users.records, (item: UserSearchItem) => { this.buildUserRow(item) }, (item: UserSearchItem) => `${item.id}_${this.isUserFollowed(item.id)}`)
          if (this.hasMore()) { this.buildLoadMore() }
        } else {
          Text('暂无用户').fontSize(14).fontColor('#666666').padding({ left: 16, top: 20 })
        }
        Blank(68)
      }.width('100%')
    }.scrollable(ScrollDirection.Vertical).scrollBar(BarState.Off).align(Alignment.Top).layoutWeight(1).width('100%')
  }

  @Builder
  buildLoadMore() {
    Row() { Text('加载更多').fontSize(14).fontColor('#D4AF37') }
      .width('100%').height(44).justifyContent(FlexAlign.Center)
      .onClick(() => { this.loadMore() })
  }

  @Builder
  buildSongRow(item: SongSearchItem) {
    Row() {
      if (item.coverUrl && item.coverUrl.length > 0) {
        CachedImage({ url: item.coverUrl, imgWidth: 40, imgHeight: 40, imgRadius: 6, fallbackColor: '#2A2A2A' })
      } else {
        Column() { Image($rawfile('icon_music.svg')).width(20).height(20).fillColor('#999999') }
          .width(40).height(40).borderRadius(6).backgroundColor('#2A2A2A')
          .justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
      }
      Column() {
        Text(item.title).fontSize(15).fontColor('#FFFFFF').maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text((item.artist || '') + ' · ' + (item.album || '')).fontSize(12).fontColor('#999999').maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).margin({ top: 2 })
      }.alignItems(HorizontalAlign.Start).layoutWeight(1).margin({ left: 10 })
      Image($rawfile('icon_play.svg')).width(24).height(24).fillColor('#EC4141').padding(4)
    }.width('100%').height(56).padding({ left: 16, right: 16 }).alignItems(VerticalAlign.Center)
    .onClick(() => { this.playSong(item) })
  }

  @Builder
  buildArtistRow(item: ArtistSearchItem) {
    Row() {
      Column() { Image($rawfile('icon_singer.svg')).width(22).height(22).fillColor('#D4AF37') }
        .width(40).height(40).borderRadius(20).backgroundColor('rgba(212,175,55,0.12)')
        .justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
      Column() {
        Text(item.name).fontSize(15).fontColor('#FFFFFF')
        Text(item.songCount.toString() + '首').fontSize(12).fontColor('#999999').margin({ top: 2 })
      }.alignItems(HorizontalAlign.Start).layoutWeight(1).margin({ left: 10 })
      Text('歌手').fontSize(12).fontColor('#999999').height(28).borderRadius(14).padding({ left: 12, right: 12 })
        .backgroundColor('rgba(255,255,255,0.08)').textAlign(TextAlign.Center)
    }.width('100%').height(56).padding({ left: 16, right: 16 }).alignItems(VerticalAlign.Center)
    .onClick(() => { this.doSearch(item.name) })
  }

  @Builder
  buildPlaylistRow(item: PlaylistSearchItem) {
    Row() {
      if (item.coverUrl && item.coverUrl.length > 0) {
        CachedImage({ url: item.coverUrl, imgWidth: 40, imgHeight: 40, imgRadius: 6, fallbackColor: '#2A2A2A' })
      } else {
        Column() { Image($rawfile('icon_playlist.svg')).width(20).height(20).fillColor('#999999') }
          .width(40).height(40).borderRadius(6).backgroundColor('#2A2A2A')
          .justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
      }
      Column() {
        Text(item.name).fontSize(15).fontColor('#FFFFFF').maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(item.songCount.toString() + '首').fontSize(12).fontColor('#999999').margin({ top: 2 })
      }.alignItems(HorizontalAlign.Start).layoutWeight(1).margin({ left: 10 })
      Text('收藏').fontSize(12).fontColor('#999999').height(28).borderRadius(14).padding({ left: 12, right: 12 })
        .backgroundColor('rgba(255,255,255,0.08)').textAlign(TextAlign.Center)
    }.width('100%').height(56).padding({ left: 16, right: 16 }).alignItems(VerticalAlign.Center)
    .onClick(() => {
      const p: Record<string, number> = { 'playlistId': item.id }
      this.pathStack.pushPathByName('PlaylistPage', p)
    })
  }

  @Builder
  buildUserRow(item: UserSearchItem) {
    Row() {
      if (item.avatarUrl && item.avatarUrl.length > 0) {
        CachedImage({ url: item.avatarUrl, imgWidth: 36, imgHeight: 36, imgRadius: 18, fallbackColor: '#D4885A' }).margin({ right: 10 })
      } else {
        Column() { Image($rawfile('icon_avatar.svg')).width(18).height(18).fillColor('#FFFFFF') }
          .width(36).height(36).borderRadius(18).backgroundColor('#D4885A')
          .justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center).margin({ right: 10 })
      }
      Text(item.nickname).fontSize(15).fontColor('#FFFFFF').layoutWeight(1)
      Text(this.isUserFollowed(item.id) ? '已关注' : '+ 关注')
        .fontSize(12)
        .fontColor(this.isUserFollowed(item.id) ? 'rgba(255,255,255,0.6)' : '#D4AF37')
        .height(28).borderRadius(14).padding({ left: 14, right: 14 })
        .backgroundColor(this.isUserFollowed(item.id) ? 'rgba(255,255,255,0.08)' : 'rgba(212,175,55,0.12)')
        .textAlign(TextAlign.Center)
        .onClick(() => { this.toggleFollowUser(item.id) })
    }.width('100%').height(56).padding({ left: 16, right: 16 }).alignItems(VerticalAlign.Center)
  }

  @Builder
  buildQuickEntries() {
    Row() {
      ForEach(this.quickEntryList, (entry: QuickEntryData) => {
        Column() {
          Image(entry.icon).width(24).height(24).fillColor('#FFFFFF')
          Text(entry.label).fontSize(13).fontColor('rgba(255,255,255,0.7)').margin({ top: 8 })
        }.layoutWeight(1).alignItems(HorizontalAlign.Center)
        .onClick(() => promptAction.showToast({ message: entry.label + '（即将上线）' }))
      })
    }.width('100%').padding({ left: 16, right: 16 }).margin({ top: 20, bottom: 28 })
  }

  @Builder
  buildSearchHistory() {
    Column() {
      if (this.searchHistory.length > 0) {
        Row() {
          Text('搜索历史').fontSize(17).fontWeight(600).fontColor('#FFFFFF')
          Blank()
          Image($rawfile('icon_trash.svg')).width(20).height(20).fillColor('rgba(255,255,255,0.5)')
            .onClick(() => { this.clearSearchHistory() })
        }.width('100%').padding({ left: 16, right: 16 })
        Flex({ wrap: FlexWrap.Wrap }) {
          ForEach(this.searchHistory, (tag: string, idx: number) => {
            Text(tag).fontSize(14).fontColor('rgba(255,255,255,0.9)').height(32).padding({ left: 14, right: 14 }).borderRadius(16)
              .backgroundColor('rgba(255,255,255,0.08)').margin({ right: idx < this.searchHistory.length - 1 ? 10 : 0, bottom: 12 })
              .onClick(() => { this.searchText = tag; this.doSearch(tag) })
          }, (tag: string) => tag)
        }.width('100%').padding({ left: 16, right: 16, top: 16 })
      }
    }.width('100%').margin({ bottom: this.searchHistory.length > 0 ? 28 : 0 })
  }

  @Builder
  buildSuggestions() {
    Column() {
      Row() {
        Text('猜你喜欢').fontSize(17).fontWeight(600).fontColor('#FFFFFF')
        Blank()
        Image($rawfile('icon_restore.svg')).width(20).height(20).fillColor('rgba(255,255,255,0.5)').onClick(() => promptAction.showToast({ message: '已刷新' }))
      }.width('100%').padding({ left: 16, right: 16 })
      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(this.suggestions, (item: SuggestionData, idx: number) => {
          Row() {
            Text(item.title).fontSize(15).fontColor('#FFFFFF')
            Blank()
            Text(item.subtitle).fontSize(12).fontColor('rgba(255,255,255,0.5)').margin({ left: 8 })
          }.width('50%').height(36)
          .padding({ left: idx % 2 === 0 ? 16 : 8, right: idx % 2 === 0 ? 8 : 16 })
          .alignItems(VerticalAlign.Center).onClick(() => this.doSearch(item.title))
        })
      }.width('100%').padding({ top: 16 })
    }.width('100%').margin({ bottom: 28 })
  }

  @Builder
  buildRankingCards() {
    Column() {
      Row() { Text('榜单').fontSize(17).fontWeight(600).fontColor('#FFFFFF') }.width('100%').padding({ left: 16, right: 16 })
      if (this.rankings.length > 0) {
        Scroll() {
          Row() {
            ForEach(this.rankings, (card: RankingCardData, cardIdx: number) => {
              this.buildRankingCard(card)
              if (cardIdx < this.rankings.length - 1) { Blank(12) }
            })
          }.padding({ left: 16, right: 16 })
        }.scrollable(ScrollDirection.Horizontal).scrollBar(BarState.Off).height(200).margin({ top: 16 })
      }
    }.width('100%').margin({ bottom: 12 })
  }

  @Builder
  buildRankingCard(card: RankingCardData) {
    Column() {
      Row() {
        Text(card.title).fontSize(15).fontWeight(FontWeight.Bold).fontColor('#FFFFFF')
        Blank()
        Row() { Image($rawfile('icon_play.svg')).width(10).height(10).fillColor('#FFFFFF'); Text('播放').fontSize(11).fontColor('#FFFFFF').margin({ left: 3 }) }
          .height(24).borderRadius(12).padding({ left: 10, right: 10 }).backgroundColor('rgba(255,255,255,0.1)').alignItems(VerticalAlign.Center)
      }.width('100%').padding({ left: 16, right: 16, top: 14, bottom: 8 })
      ForEach(card.songs, (song: RankingSongData, idx: number) => {
        Row() {
          Text(song.rank.toString()).fontSize(15)
            .fontWeight(song.rank <= 3 ? FontWeight.Bold : FontWeight.Normal)
            .fontColor(song.rank <= 3 ? '#FF3B30' : 'rgba(255,255,255,0.5)').width(24)
          Text(song.name).fontSize(15).fontColor('#FFFFFF').maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).layoutWeight(1)
          if (song.tag.length > 0) { Text(song.tag).fontSize(10).fontColor('#FFFFFF').height(18).padding({ left: 6, right: 6 }).borderRadius(4).backgroundColor(this.tagColor(song.tag)) }
        }.width('100%').height(22).padding({ left: 16, right: 16 }).margin({ bottom: idx < card.songs.length - 1 ? 16 : 8 }).alignItems(VerticalAlign.Center)
        .onClick(() => this.doSearch(song.name))
      })
    }.width(200).backgroundColor('#1E1E1E').borderRadius(12)
  }
}

interface QuickEntryData { label: string; icon: Resource }
interface SuggestionData { title: string; subtitle: string }
interface RankingSongData { rank: number; name: string; tag: string }
interface RankingCardData { title: string; songs: RankingSongData[] }

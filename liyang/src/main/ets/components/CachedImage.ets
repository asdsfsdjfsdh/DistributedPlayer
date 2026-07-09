/**
 * CachedImage — 带磁盘缓存的图片组件
 *
 * 设计:
 *   - 输入 url 网络封面, 内部异步通过 ImageCacheService 决策
 *   - 命中本地: 直接 Image(本地路径) 立即显示 (零延迟)
 *   - 未命中:   触发后台下载, 期间显示占位 SVG, 完成后切换为本地路径
 *   - 失败:     永久回退到 rawfile 占位 SVG, 不重试
 *
 * 防重入策略:
 *   - aboutToAppear 记录 lastLoadedUrl, 同一 URL 已加载则跳过
 *   - URL 变化时重置状态, 重新触发加载
 *   - isLoading 标志位防止同一实例并发 loadAsync
 *   - Grid/Scroll 回收重建实例时, lastLoadedUrl 自动重置 (新实例), 走缓存命中快路径
 */
import { ImageCacheService } from '../service/ImageCacheService'
import { hilog } from '@kit.PerformanceAnalysisKit'

const DOMAIN = 0x000D
const TAG = 'CachedImage'

@Component
export struct CachedImage {
  @Prop @Watch('onUrlChange') url: string = ''
  @Prop imgWidth: Length = '100%'
  @Prop imgHeight: Length = '100%'
  @Prop imgRadius: number = 0
  @Prop fallbackIcon: Resource = $rawfile('icon_cover_placeholder.svg')
  @Prop fallbackColor: string = '#1A1A1A'

  @State localPath: string = ''
  @State failed: boolean = false

  /** 上次成功加载的 url, 用于去重 */
  private lastLoadedUrl: string = ''
  /** 并发防护: true 时有 loadAsync 仍在执行 */
  private isLoading: boolean = false

  aboutToAppear(): void {
    this.tryLoad()
  }

  onUrlChange(): void {
    hilog.info(DOMAIN, TAG, 'onUrlChange: %{public}s -> %{public}s', this.lastLoadedUrl.substring(0, 40), this.url.substring(0, 40))
    if (this.url !== this.lastLoadedUrl) {
      this.tryLoad()
    }
  }

  private tryLoad(): void {
    if (this.url.length === 0) {
      this.localPath = ''
      this.failed = true
      return
    }
    // 同一 URL 且已有结果 (成功或失败), 跳过
    if (this.url === this.lastLoadedUrl) {
      return
    }
    // URL 变了, 重置为新请求
    if (this.url !== this.lastLoadedUrl) {
      this.localPath = ''
      this.failed = false
      this.isLoading = false
    }
    this.lastLoadedUrl = this.url
    if (!this.isLoading) {
      this.isLoading = true
      this.loadAsync()
    }
  }

  /**
   * 异步加载封面: 先查本地, 再触发下载, 失败兜底
   */
  private async loadAsync(): Promise<void> {
    try {
      const path = await ImageCacheService.load(this.url)
      // 防止异步返回时 url 已变更, 结果应用到错误请求
      if (this.url !== this.lastLoadedUrl) {
        return
      }
      if (path.length > 0) {
        this.localPath = path
        this.failed = false
      } else {
        this.failed = true
      }
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'CachedImage load failed: %{public}s', (err as Error).message)
      this.failed = true
    } finally {
      this.isLoading = false
    }
  }

  build() {
    if (this.localPath.length > 0) {
      // ArkUI Image 加载沙箱文件必须用 file:// 前缀, 绝对路径直接传会被当作 asset 导致 GetAsset failed
      Image('file://' + this.localPath)
        .width(this.imgWidth)
        .height(this.imgHeight)
        .borderRadius(this.imgRadius)
        .objectFit(ImageFit.Cover)
    } else {
      Column() {
        Image(this.fallbackIcon)
          .width(this.calcFallbackSize())
          .height(this.calcFallbackSize())
          .fillColor('#888888')
      }
      .width(this.imgWidth)
      .height(this.imgHeight)
      .borderRadius(this.imgRadius)
      .backgroundColor(this.fallbackColor)
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
    }
  }

  /**
   * fallback SVG 占位尺寸 — 取 imgWidth/imgHeight 的较小值的 1/2
   */
  private calcFallbackSize(): number {
    const w = this.parseLVP(this.imgWidth)
    const h = this.parseLVP(this.imgHeight)
    if (w <= 0 || h <= 0) {
      return 24
    }
    return Math.max(16, Math.min(w, h) / 2)
  }

  /**
   * 将 Length 转 number vp
   * - '100%' -> -1, 调用方 fallback 24
   * - 48 -> 48
   */
  private parseLVP(len: Length): number {
    if (typeof len === 'number') {
      return len as number
    }
    const s = len as string
    if (s.endsWith('vp')) {
      return parseFloat(s.substring(0, s.length - 2))
    }
    if (s.endsWith('px')) {
      return parseFloat(s.substring(0, s.length - 2)) / 3
    }
    if (s.endsWith('%')) {
      return -1
    }
    return parseFloat(s)
  }
}
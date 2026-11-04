# VideoKit-iOS Agent Guidance (AGENTS.md)

`VideoKit-iOS` 是基于 **SwiftUI** + **AVFoundation** + **Metal / CoreImage** 构建的工业级 iOS 音视频解决方案全家桶。

---

## 1. 模块化架构划分 (Module Architecture)

系统被划分为宿主示例 App（`Sample`）与独立 SDK 核心库（`VideoKit`）：

```
VideoKit-iOS/
├── Package.swift                  # Swift Package Manager 工程规范文件
├── project.yml                    # XcodeGen 描述文件，自动生成 VideoKitDemo.xcodeproj
├── VideoKitDemo.xcodeproj         # 示例应用工程
├── Sources/
│   └── VideoKit/
│       ├── Feed/                  # 竖滑短视频流 (VerticalPagerView / FeedPlayerView / FeedPlayerPool / MicroProgressBar / BreathingLine)
│       ├── VOD/                   # 沉浸点播 (VodPlayer / VodPlayerView / Overlay / 手势 / 弹幕 / 字幕 / 画质 / 断点续播 / 锁屏)
│       ├── Clip/                  # 视频剪辑 (ClipEngine / ClipParams / TimelineTrackVisualizer)
│       ├── Cache/                 # 1GB LRU 本地磁盘缓存与双向预加载队列 (VideoCacheManager / PreloadQueue)
│       └── Utils/                 # 日志系统 (VideoKitLog)
├── Sample/                        # 示例应用层 (SwiftUI 架构)
│   ├── VideoKitApp.swift          # App 入口
│   ├── MainHomeView.swift         # 首页功能卡片式导航
│   ├── FeedScreen.swift           # 短视频沉浸全屏页面
│   ├── VodScreen.swift            # 长视频点播页面
│   ├── ClipScreen.swift           # 剪辑调参工作台页面
│   └── SampleMediaCatalog.swift   # 官方高品质音视频测试流
└── Tests/
    └── VideoKitTests/             # 核心单元测试
```

---

## 2. 关键核心机制与踩坑防护 (Key Mechanisms & Caveats)

### 2.1 主线程锁与死锁防御 (Deadlock Mitigation)
- **踩坑点**：在多组件调度中，`FeedPlayerPool` 与 `VideoCacheManager` 若采用不可重入的 `NSLock`，当同一线程内部发生嵌套调用（例如 `activate` 内部直接调用 `player(for:videoUrl:)`）时，会瞬间触发不可重入死锁（Deadlock），导致主线程永久卡死、无法进入界面。
- **防护规范**：
  - 全面使用 **`NSRecursiveLock`** 代替 `NSLock`，保证同一线程安全穿透嵌套调用；
  - `AVAudioSession` 的激活配置必须放在后台全局异步队列中执行，避免对主线程 UI 渲染造成同步阻塞。

### 2.2 竖滑短视频流 (Feed Vertical Paging & Preload)
- **真正的上下竖滑实现**：SwiftUI 原生 `TabView.tabViewStyle(.page)` 在多数版本下仅支持水平方向翻页。本项目基于 `UIPageViewController(navigationOrientation: .vertical)` 封装为 `VerticalPagerView`，提供原生顺滑的垂直手势。
- **独立播放器与进度隔离**：
  - 杜绝全局共享单例播放器导致的切页串音与进度错乱问题；
  - 每个卡片持有独立的 `FeedItemPlayer` 实例，由 `FeedPlayerPool` 集中调度：仅激活当前 `settledIndex` 对应的播放器，并自动暂停其他所有页面。
- **🚀 工业级双向预加载队列 (Bidirectional Preload Queue)**：
  - 在起播当前 `page` 时，后台异步线程（`PreloadQueue`）提前将下一个视频 `page + 1` 与上一个视频 `page - 1` 的前 2MB 数据静默拉取至本地 1GB LRU 磁盘缓存（`VideoCacheManager`），实现上下双向切页 0ms 闪电起播；
  - 智能命中检测：磁盘已存在分片时自动 0 延迟跳过，杜绝冗余网络开销与电量损耗。
- **两阶段加载视觉与呼吸灯**：
  - **首帧渲染前**：显示封面 Cover + 居中 Loading 圈；
  - **首帧渲染后**：封面以 200ms 属性动画平滑渐隐，杜绝黑屏闪烁；
  - **二次缓冲**：隐藏居中圈，启动底部微光脉冲呼吸灯（`BreathingLineView`），保持视频中央 0 遮挡。
- **🎞️ 抖音级底部微型拖拽进度条 (`FeedMicroProgressBar`)**：
  - 常态 2pt 极细微半透明白线，按压/拖拽时平滑放大至 6pt，浮现高光纯白 Thumb 并跟随时间胶囊气泡（如 `00:15 / 00:45`），松手准时 Seek。

### 2.3 沉浸长视频点播 (VOD & PiP Mode)
- **100% 自研沉浸 Overlay**：0 原生系统控件干扰，完全基于 SwiftUI 自研。
- **手势控制体系**：
  - 左屏上下滑动 $\rightarrow$ 动态调节屏幕亮度（带 HUD 居中浮层）；
  - 右屏上下滑动 $\rightarrow$ 动态调节系统音量（带 HUD 居中浮层）；
  - **⚡ 长按 2.0x 极速快进** $\rightarrow$ 长按屏幕任意位置触发 2X 倍速播放，顶部浮现 `⚡ 正在 2X 极速快进中...` 橙色微光胶囊，松开自动恢复原速。
- **🔒 屏幕锁 / 防误触**：左侧悬浮锁屏键，锁定后屏蔽手势、快进与上下控制栏。
- **⏱️ 记忆播放 / 断点续播**：`VodProgressStore` 本地持久化断点，二次进入自动定位并提示 `已为你自动续播至 XX:XX`（含【重新开始】按钮）。
- **60fps 防重叠滚动弹幕系统 (`DanmakuView`)**：多轨道防碰撞滚动弹幕，支持实时发送与开关。
- **影视级双语字幕 / CC**：底部居中影视级描边渲染。
- **系统级画中画 (Picture-in-Picture)**：通过 `AVPictureInPictureController` 支持后台小窗持续播放。

### 2.4 视频编辑与调参 (Clip Engine)
- **时间轴波形轨 (`TimelineTrackVisualizer`)**：动态绘制 40 组高低起伏的音频波形柱与胶卷切片，实时呈现剪裁高亮选区。
- **6 大专业电影级滤镜**：`Original`, `Vivid`, `Warm`, `Mono`, `Cyberpunk`, `Vintage`。
- **色彩无级调节**：亮度 (Brightness), 对比度 (Contrast), 饱和度 (Saturation)。
- **硬件转码导出 (`ClipEngine`)**：基于 `AVAssetExportSession` 导出高质量 MP4。

---

## 3. 构建与验证指令 (Build & Test)

```bash
# 生成 Xcode 工程 (XcodeGen)
xcodegen generate

# 全量构建示例应用 (xcodebuild)
xcodebuild -project VideoKitDemo.xcodeproj -scheme VideoKitDemo -destination 'generic/platform=iOS Simulator' build CODE_SIGNING_ALLOWED=NO

# 使用 Swift Package Manager 构建核心库
swift build
```

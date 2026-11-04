# VideoKit-iOS Agent Guidance (AGENTS.md)

`VideoKit-iOS` 是基于 **SwiftUI** + **AVFoundation** + **Metal / CoreImage** 构建的工业级 iOS 音视频解决方案全家桶。

---

## 1. 模块化架构划分 (Module Architecture)

系统被划分为宿主示例 App（`Sample`）与核心库（`VideoKit`）：

```
VideoKit-iOS/
├── Package.swift                  # Swift Package Manager 核心工程描述
├── project.yml                    # XcodeGen 描述文件，自动生成 VideoKitDemo.xcodeproj
├── VideoKitDemo.xcodeproj         # 示例应用工程
├── Sources/
│   └── VideoKit/
│       ├── Feed/                  # 竖滑短视频流 (FeedPlayerView / PreloadQueue / BreathingLine / MicroProgressBar)
│       ├── VOD/                   # 沉浸点播 (VodPlayer / VodPlayerView / Overlay / 手势 / 弹幕 / 字幕 / 画质 / 断点续播 / 锁屏)
│       ├── Clip/                  # 视频剪辑 (ClipEngine / ClipParams / TimelineTrackVisualizer)
│       └── Cache/                 # 视频磁盘缓存管理器 (VideoCacheManager · 1GB LRU · 边播边存 · 双向预拉取)
├── Sample/                        # 示例应用层 (SwiftUI 架构)
│   ├── VideoKitApp.swift          # App 入口
│   ├── MainHomeView.swift         # 首页卡片式导航
│   ├── FeedScreen.swift           # 短视频沉浸页面
│   ├── VodScreen.swift            # 长视频点播页面
│   ├── ClipScreen.swift           # 剪辑工作台页面
│   └── SampleMediaCatalog.swift   # 官方高品质音视频测试流
└── Tests/
    └── VideoKitTests/             # 核心单元测试
```

---

## 2. 关键核心机制与开发规范 (Key Mechanisms & Guidelines)

### 2.1 竖滑短视频流 (Feed Smooth Paging & Preload)
- **🚀 工业级双向预加载队列 (Bidirectional Preload Queue)**：
  - 在起播当前 `page` 时，后台异步线程（`PreloadQueue`）提前将下一个视频 `page + 1` 与上一个视频 `page - 1` 的前 2MB 数据静默拉取至本地 1GB LRU 磁盘缓存（`VideoCacheManager`），无论向上滑还是向下滑切页全部 0ms 闪电起播；
  - 智能命中检测：磁盘已存在分片时自动 0 延迟跳过，杜绝冗余网络开销与电量损耗。
- **两阶段加载视觉 (Two-Phase Visual)**：
  - **首帧渲染前**：显示封面 Cover + 居中 Loading 圈；
  - **首帧渲染后**：封面以 200ms 属性动画平滑渐隐，杜绝黑屏闪烁；
  - **播放中二次缓冲**：隐藏居中圈，启动底部微光脉冲呼吸灯（`BreathingLineView`），保持视频中央 0 遮挡。
- **🎞️ 抖音级底部微型拖拽进度条 (`FeedMicroProgressBar`)**：
  - 常态 2pt 极细微半透明白线，按压/拖拽时平滑放大至 6pt，浮现高光纯白 Thumb 并跟随时间胶囊气泡（如 `00:15 / 00:45`），松手准时 Seek。
- **双击点赞与单击播放/暂停**：
  - 单击视频任意位置切换暂停/播放，暂停时中央浮现半透明大播放图标；
  - 双击屏幕触发粉色大爱心弹性放大动效。

### 2.2 沉浸长视频点播 (VOD & PiP Mode)
- **100% 自研沉浸 Overlay**：0 原生系统控件干扰，完全基于 SwiftUI 自研。
- **手势控制体系**：
  - 左屏上下滑动 $\rightarrow$ 动态调节屏幕亮度（带 HUD 居中浮层）；
  - 右屏上下滑动 $\rightarrow$ 动态调节系统音量（带 HUD 居中浮层）；
  - **⚡ 长按 2.0x 极速快进** $\rightarrow$ 长按屏幕任意位置触发 2X 倍速播放，顶部浮现 `⚡ 正在 2X 极速快进中...` 橙色微光胶囊，松开自动恢复原速。
- **🔒 屏幕锁 / 防误触**：左侧悬浮锁屏键，锁定后屏蔽手势、快进与上下控制栏。
- **⏱️ 记忆播放 / 断点续播**：`VodProgressStore` 本地持久化断点，二次进入自动定位并提示 `已为你自动续播至 XX:XX`（含【重新开始】按钮）。
- **60fps 防重叠滚动弹幕系统 (`DanmakuView`)**：多轨道防碰撞滚动弹幕，支持实时发送与开关。
- **影视级双语字幕 / CC**：底部居中影视级描边渲染。
- **系统级画中画 (Picture-in-Picture)**：支持后台小窗持续播放。
- **播放结束自动重播**：播放完毕自动展示重播面板并一键重头起播。

### 2.3 视频编辑与调参 (Clip Engine)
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
swift build -Xswiftc "-sdk" -Xswiftc "$(xcrun --sdk iphonesimulator --show-sdk-path)" -Xswiftc "-target" -Xswiftc "arm64-apple-ios15.0-simulator"
```

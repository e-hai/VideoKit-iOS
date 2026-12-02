# VideoKit-iOS 🎬

[![Release](https://img.shields.io/github/v/release/e-hai/VideoKit-iOS?color=blue&label=Release)](https://github.com/e-hai/VideoKit-iOS/releases)
[![Platform](https://img.shields.io/badge/Platform-iOS%2015.0%2B-blue.svg)](https://developer.apple.com/ios/)
[![Swift](https://img.shields.io/badge/Swift-5.9%20%7C%206.0-orange.svg)](https://swift.org)
[![Xcode](https://img.shields.io/badge/Xcode-15.0%2B-brightgreen.svg)](https://developer.apple.com/xcode/)
[![SwiftPM](https://img.shields.io/badge/SPM-compatible-brightgreen.svg)](https://swift.org/package-manager/)
[![License](https://img.shields.io/badge/License-Apache%202.0-blue.svg)](LICENSE)

**VideoKit-iOS** 是一个基于 **SwiftUI** + **AVFoundation** + **Metal / CoreImage** 构建的工业级 iOS 音视频 SDK 全家桶。涵盖 **竖滑短视频 Feed（双向预加载队列 + 抖音级微型进度条）**、**沉浸点播 VOD（7大工业级特性 + 系统级画中画 PiP）**、**剪辑调参 Clip（时间轴波形轨 + 滤镜硬件导出）** 以及 **1GB LRU 本地磁盘缓存池（边播边存）**。

---

## 📐 架构与设计全景 (Architecture Overview)

```mermaid
flowchart TD
    App["宿主 App (SwiftUI / UIKit)"] --> VideoKit["VideoKit 核心 SDK"]

    subgraph Core ["VideoKit 核心能力"]
        VideoKit --> Feed["Feed 竖滑流 (VerticalPagerView + FeedPlayerPool + MicroProgressBar)"]
        VideoKit --> Vod["VOD 沉浸点播 (手势 HUD / 2X 极速快进 / 弹幕 / 双语字幕 / 续播 / 锁屏)"]
        VideoKit --> Clip["Clip 剪辑 (ClipEngine + TimelineTrackVisualizer + 电影滤镜)"]
        VideoKit --> Cache["Cache 缓存 (1GB LRU VideoCacheManager + 双向预加载队列)"]
    end

    subgraph TechStack ["底层音视频技术栈"]
        Feed --> AV["AVFoundation (AVPlayer / AVPlayerLayer)"]
        Vod --> AV
        Vod --> PiP["AVPictureInPictureController 系统画中画"]
        Clip --> CI["CoreImage 图像滤镜渲染"]
        Clip --> Export["AVAssetExportSession 硬件转码导出"]
        Cache --> IO["URLSession 异步流式拉取 + FileHandle 分片落盘"]
    end
```

---

## 🌟 核心特性矩阵 (Feature Matrix)

| 业务板块 | 核心特性 | 技术亮点 |
| :--- | :--- | :--- |
| **⚡ 竖滑 Feed (`Feed`)** | 0ms 闪电起播 · 真正垂直沉降 | 🚀 **双向预加载队列 (Bidirectional Preload)**：起播当前页静默拉取前后页 2MB 分片<br>📱 **真正的垂直竖滑容器 (`VerticalPagerView`)**：基于 `UIPageViewController` 封装<br>🎞️ **抖音级微型拖拽进度条 (`FeedMicroProgressBar`)**：常态 2pt，按压粗化至 6pt 带时间气泡<br>💡 **两阶段视觉加载与底部呼吸微光线 (`BreathingLineView`)**<br>🔒 **`NSRecursiveLock` 独立播放调度池 (`FeedPlayerPool`)**：各卡片进度完全隔离，0 串台 0 死锁 |
| **🎬 沉浸点播 (`VOD`)** | **7 大工业级体验全家桶** | ⚡ **长按 2.0x 极速快进**（带高光橙色微光 HUD 提示）<br>🎚️ **双侧手势控制**：左侧滑动调节屏幕亮度，右侧滑动调节系统音量（带居中 HUD）<br>🔒 **屏幕防误触锁**：一键锁定全屏，屏蔽手势与控制栏<br>⏱️ **记忆播放 / 断点续播 (`VodProgressStore`)**：本地持久化，二次进入无缝定位<br>💬 **影视级外挂双语字幕 / CC**：画面居中影视级描边渲染<br>🚀 **60fps Canvas 防重叠滚动弹幕 (`DanmakuView`)**：多轨碰撞检测，实时发送与开关<br>📱 **系统级画中画 (Picture-in-Picture)**：后台小窗无缝持续播放 |
| **✂️ 视频剪辑 (`Clip`)** | 时间轴波形轨与硬件导出 | 📊 **Canvas 动态音频胶卷波形轨 (`TimelineTrackVisualizer`)**<br>🎨 **6 大专业电影级滤镜**（Original, Vivid, Warm, Mono, Cyberpunk, Vintage）<br>🎛️ **色彩无级调节**（亮度 / 对比度 / 饱和度实时预览）<br>⚡ **`ClipEngine` 硬件转码导出**：基于 `AVAssetExportSession` 导出高保真 MP4 |
| **💾 磁盘缓存 (`Cache`)** | 1GB LRU 高性能缓存池 | **`VideoCacheManager` 本地分片管理**，边播边存，已缓存分片 0 延迟秒开，跳过冗余网络请求 |

---

## 📦 依赖引入 (Installation via SwiftPM)

### 方式 1：Xcode 可视化集成 (推荐)
1. 在 Xcode 菜单栏中依次点击：`File` $\rightarrow$ `Add Package Dependencies...`
2. 在右上角搜索框中输入 Git 仓库地址：
   ```text
   https://github.com/e-hai/VideoKit-iOS.git
   ```
3. Dependency Rule 选择 **Exact Version** 并填入 `1.0.3`（或选择 **Up to Next Major Version**）。
4. 在目标 App Target 的 `Frameworks, Libraries, and Embedded Content` 中勾选 `VideoKit`。

---

### 方式 2：`Package.swift` 声明引入
如果你的工程基于 SwiftPM 构建，在 `Package.swift` 中添加依赖：

```swift
// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "MyApp",
    dependencies: [
        .package(url: "https://github.com/e-hai/VideoKit-iOS.git", exact: "1.0.3")
    ],
    targets: [
        .target(
            name: "MyApp",
            dependencies: [
                .product(name: "VideoKit", package: "VideoKit-iOS")
            ]
        )
    ]
)
```

---

### 3. 配置权限与后台模式 (Info.plist)

#### 1. 网络访问配置 (ATS)
如需播放 HTTP 视频源或自定义 CDN 流，请在 `Info.plist` 中声明网络传输安全权限：

```xml
<key>NSAppTransportSecurity</key>
<dict>
    <key>NSAllowsArbitraryLoads</key>
    <true/>
</dict>
```

#### 2. 系统画中画与后台音频播放 (可选)
若需支持系统级画中画 (Picture-in-Picture) 或锁屏后台播放，请在 `Info.plist` 中添加后台模式：

```xml
<key>UIBackgroundModes</key>
<array>
    <string>audio</string>
</array>
```

---

## 🚀 快速上手与使用指南 (Usage Guide)

### 1. 竖滑短视频流 (Feed)
使用真正上下滑动的 `VerticalPagerView`，结合 `FeedPlayerPool` 与双向预加载队列实现秒播：

```swift
import SwiftUI
import VideoKit

struct ShortVideoFeedScreen: View {
    @State private var currentIndex: Int = 0
    let videoList: [MyVideoItem]

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            // 🚀 真正垂直上下竖滑分页容器 (VerticalPagerView)
            VerticalPagerView(
                data: videoList,
                currentIndex: $currentIndex,
                onPageSettled: { settledIndex in
                    guard videoList.indices.contains(settledIndex) else { return }
                    let item = videoList[settledIndex]
                    
                    // 1. 沉降定格时激活当前视频播放，并自动暂停其他所有页面
                    FeedPlayerPool.shared.activate(index: settledIndex, videoUrl: item.url)

                    // 2. 触发双向预加载队列 (当前页前后各 2MB 分片静默下载至 1GB LRU 缓存)
                    let urls = videoList.map { $0.url }
                    PreloadQueue.shared.preloadBidirectional(
                        currentIndex: settledIndex,
                        urls: urls
                    )
                }
            ) { index, item in
                // 专属独立播放器视图，彻底隔离播放进度
                FeedPlayerView(
                    index: index,
                    videoUrl: item.url,
                    author: item.author,
                    title: item.title,
                    isActive: index == currentIndex
                )
            }
            .ignoresSafeArea()
        }
        .onAppear {
            if let first = videoList.first {
                FeedPlayerPool.shared.activate(index: 0, videoUrl: first.url)
            }
            PreloadQueue.shared.preloadBidirectional(
                currentIndex: 0,
                urls: videoList.map { $0.url }
            )
        }
        .onDisappear {
            FeedPlayerPool.shared.pauseAll()
        }
    }
}
```

#### Feed 播放倍速控制 API (`1.0.3+`)
`FeedItemPlayer` 与 `FeedPlayerPool` 提供原生倍速接口，宿主现在可以直接调用 `setPlaybackRate` / `setPlaybackRateForAll` 替代直接操作底层 `AVPlayer.rate` 的临时路径：

```swift
// 1. 单页独立倍速控制（默认 1.0，自动 clamp 至 0.5...3.0；暂停态不误起播，play/循环/readyToPlay 后自动保持）
itemPlayer.setPlaybackRate(1.5)
let currentRate = itemPlayer.playbackRate

// 2. 全局播放池统一设速（应用至所有已有卡片，后续新滑入的卡片自动继承该倍速）
FeedPlayerPool.shared.setPlaybackRateForAll(2.0)
```

---

### 2. 沉浸点播 VOD (7 大工业级特性全家桶)
开箱即用的长视频点播全自研 Overlay 组件：

```swift
import SwiftUI
import VideoKit

struct MyVodScreen: View {
    @Environment(\.dismiss) private var dismiss
    let videoUrl = "https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4"

    var body: some View {
        VodPlayerView(
            videoUrl: videoUrl,
            title: "VideoKit 沉浸式点播示例",
            onBackClick: {
                dismiss()
            }
        )
    }
}
```

内置完整功能：
- **左右分屏滑动手势**：左侧上下滑调节屏幕亮度，右侧上下滑调节系统音量（带居中 HUD）；
- **⚡ 长按 2.0x 极速快进**：长按屏幕任意位置触发 2.0x 播放，顶部浮现 `⚡ 正在 2X 极速快进中...` 橙色微光胶囊，松手自动恢复；
- **🔒 屏幕防误触锁**：左侧悬浮锁屏按钮，一键屏蔽所有手势与控制栏；
- **⏱️ 断点续播**：自动持久化播放断点，二次进入提示 `已为你自动续播至 XX:XX`；
- **💬 60fps 弹幕与双语字幕**：高性能滚动弹幕与影视级描边字幕，支持快捷开关；
- **📱 系统画中画**：支持切后台小窗持续播放。

---

### 3. 视频剪辑调参引擎 (ClipEngine)

```swift
import VideoKit

let clipEngine = ClipEngine()

// 1. 设置色彩调节与滤镜
clipEngine.applyFilter("Vivid") // 可选: Original, Vivid, Warm, Mono, Cyberpunk, Vintage
clipEngine.updateAdjustments(
    brightness: 0.1,  // 亮度 (-1.0 ~ 1.0)
    contrast: 1.2,    // 对比度 (0.0 ~ 2.0)
    saturation: 1.3   // 饱和度 (0.0 ~ 2.0)
)

// 2. 裁剪时间范围 (秒)
clipEngine.currentParams.trimStartSec = 2.0
clipEngine.currentParams.trimEndSec = 15.0

// 3. 硬件异步导出转码
clipEngine.exportVideo(
    sourceUrl: sourceFileUrl,
    outputUrl: destinationFileUrl
) { result in
    switch result {
    case .success(let outputUrl):
        print("🎉 导出成功: \(outputUrl.path)")
    case .failure(let error):
        print("❌ 导出失败: \(error.localizedDescription)")
    }
}
```

---

### 4. 1GB LRU 磁盘缓存管理 (VideoCacheManager)

```swift
import VideoKit

// 1. 预拉取指定视频前 2MB 数据至本地磁盘
VideoCacheManager.shared.preload(url: "https://example.com/video.mp4", bytes: 2 * 1024 * 1024)

// 2. 获取经过缓存代理的可播放 URL (若已缓存则秒开)
let playableUrl = VideoCacheManager.shared.playableURL(for: "https://example.com/video.mp4")

// 3. 异步清理所有过期磁盘缓存
VideoCacheManager.shared.cleanDiskCache()
```

---

## 🛠️ 本地编译与运行 Demo (Build & Run)

本项目使用 [XcodeGen](https://github.com/yonaskolb/XcodeGen) 管理工程：

```bash
# 1. 克隆仓库
git clone git@github.com:e-hai/VideoKit-iOS.git
cd VideoKit-iOS

# 2. 生成 Xcode 示例应用工程
xcodegen generate

# 3. 命令行验证编译
xcodebuild -project VideoKitDemo.xcodeproj -scheme VideoKitDemo -destination 'generic/platform=iOS Simulator' build CODE_SIGNING_ALLOWED=NO

# 4. 双击打开 Xcode 运行体验
open VideoKitDemo.xcodeproj
```

---

## 📄 开源许可 (License)
VideoKit-iOS 采用 [Apache 2.0 License](LICENSE) 授权开源协议。

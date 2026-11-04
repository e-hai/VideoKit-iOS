# VideoKit-iOS 🎬

[![Platform](https://img.shields.io/badge/Platform-iOS%2015.0%2B-blue.svg)](https://developer.apple.com/ios/)
[![Swift](https://img.shields.io/badge/Swift-5.9%20%7C%206.0-orange.svg)](https://swift.org)
[![Xcode](https://img.shields.io/badge/Xcode-15.0%2B-brightgreen.svg)](https://developer.apple.com/xcode/)
[![SwiftPM](https://img.shields.io/badge/SPM-compatible-brightgreen.svg)](https://swift.org/package-manager/)

**VideoKit-iOS** 是基于 **SwiftUI** + **AVFoundation** + **Metal / CoreImage** 构建的工业级 iOS 音视频 SDK 全家桶。涵盖 **竖滑 Feed（双向预加载队列 + 抖音级微型进度条）**、**沉浸点播 VOD（7大工业级特性 + PiP）** 以及 **剪辑调参 Clip（时间轴波形轨 + 滤镜导出）**。

---

## 📐 核心能力与特性全景

| 模块 | 核心能力 | 技术亮点 |
|:---|:---|:---|
| **⚡ 竖滑短视频 (Feed)** | 0ms 闪电起播 · 双向预拉取 · 微型进度条 · 呼吸灯 | **双向预加载队列 (Bidirectional Preload)** + **抖音级微型拖拽进度条 (`FeedMicroProgressBar`)** + **两阶段加载与底部微光呼吸灯 (`BreathingLineView`)** |
| **🎬 沉浸点播 (VOD)** | 7大工业级体验 · 全自研 Overlay · 双侧滑动手势 | **双侧滑动亮度/音量 HUD** + **⚡ 长按 2.0x 极速快进** + **60fps 防重叠滚动弹幕 (`DanmakuView`)** + **断点续播 (`VodProgressStore`)** + **双语字幕 / CC** + **画中画 (PiP)** |
| **✂️ 视频剪辑 (Clip)** | 时间轴波形轨 · 毫秒级裁剪 · 滤镜调色 · 硬件导出 | **Canvas 可视化音频胶卷波形轨 (`TimelineTrackVisualizer`)** + **6 大电影级滤镜** + **色彩无级调节 (亮度/对比度/饱和度)** + **`AVAssetExportSession` 导出** |
| **💾 磁盘缓存 (Cache)** | 1GB LRU 缓存池 · 边播边存 · 秒读命中 | **`VideoCacheManager` 本地分片管理** + **智能跳过命中检测，0 冗余流量消耗** |

---

## 📦 依赖引入 (Installation via SwiftPM)

### 1. Swift Package Manager (推荐)
在 Xcode 项目中，选择 `File` -> `Add Package Dependencies...`，输入仓库地址：

```text
git@github.com:e-hai/VideoKit-iOS.git
```

并在所需 Target 的 `Frameworks, Libraries, and Embedded Content` 中添加 `VideoKit`。

### 2. Package.swift 依赖
```swift
dependencies: [
    .package(url: "git@github.com:e-hai/VideoKit-iOS.git", from: "1.0.0")
]
```

---

## 🛠️ 项目构建与运行 (Build & Run)

本项目使用 [XcodeGen](https://github.com/yonaskolb/XcodeGen) 统一管理工程结构：

```bash
# 1. 克隆代码
git clone git@github.com:e-hai/VideoKit-iOS.git
cd VideoKit-iOS

# 2. 生成 Xcode 工程
xcodegen generate

# 3. 命令行编译示例应用
xcodebuild -project VideoKitDemo.xcodeproj -scheme VideoKitDemo -destination 'generic/platform=iOS Simulator' build CODE_SIGNING_ALLOWED=NO

# 4. 双击打开 Xcode 运行
open VideoKitDemo.xcodeproj
```

---

## 📄 License
VideoKit-iOS is licensed under the Apache 2.0 License.

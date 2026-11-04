import SwiftUI
import AVFoundation
#if canImport(UIKit)
import UIKit
import MediaPlayer

/// 沉浸长视频点播全自研 Overlay 交互视图 (VodPlayerView)
public struct VodPlayerView: View {
    public let videoUrl: String
    public let title: String
    public var onBackClick: (() -> Void)?
    
    @StateObject private var vodPlayer = VodPlayer()
    
    // UI 控制状态
    @State private var showControls: Bool = true
    @State private var isLocked: Bool = false
    @State private var isDanmakuOn: Bool = true
    @State private var isSubtitleOn: Bool = true
    @State private var showQualityMenu: Bool = false
    
    // 手势状态
    @State private var brightnessHUD: Double? = nil
    @State private var volumeHUD: Double? = nil
    @State private var dragPositionSec: Double = 0
    @State private var isScrubbing: Bool = false
    
    // 弹幕池
    @State private var danmakuItems: [DanmakuItem] = [
        DanmakuItem(text: "🔥 60fps 弹幕全开，丝滑顺畅！", color: .yellow, trackIndex: 0, speed: 5.5),
        DanmakuItem(text: "前方高能，4K 蓝光画质太顶了！", color: .white, trackIndex: 1, speed: 6.0),
        DanmakuItem(text: "2X 极速快进体验无敌", color: Color(red: 1.0, green: 0.5, blue: 0.2), trackIndex: 2, speed: 5.0)
    ]
    
    public init(videoUrl: String, title: String, onBackClick: (() -> Void)? = nil) {
        self.videoUrl = videoUrl
        self.title = title
        self.onBackClick = onBackClick
    }
    
    public var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            
            ZStack {
                Color.black.ignoresSafeArea()
                
                // 1. 底层视频图层
                AVPlayerLayerView(player: vodPlayer.player, videoGravity: .resizeAspect)
                    .ignoresSafeArea()
                
                // 2. 60fps 弹幕层
                DanmakuView(isEnabled: isDanmakuOn, items: danmakuItems)
                    .padding(.top, 40)
                
                // 3. 影视级双语字幕
                if isSubtitleOn {
                    VStack {
                        Spacer()
                        SubtitleOverlayView(
                            currentSubtitle: SubtitleItem(
                                startTime: 0,
                                endTime: 100,
                                primaryText: "VideoKit 工业级长视频沉浸式点播体验",
                                secondaryText: "Industry-grade Immersive VOD Playback Engine"
                            )
                        )
                    }
                }
                
                // 4. ⚡ 2.0x 极速快进胶囊提示
                if vodPlayer.isFastForwarding {
                    VStack {
                        HStack(spacing: 6) {
                            Image(systemName: "bolt.fill")
                                .foregroundColor(.orange)
                            Text("⚡ 正在 2X 极速快进中...")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(.white)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Color.black.opacity(0.75))
                        .clipShape(Capsule())
                        .overlay(Capsule().stroke(Color.orange.opacity(0.8), lineWidth: 1))
                        .padding(.top, 24)
                        
                        Spacer()
                    }
                }
                
                // 5. 亮度与音量调节 HUD 居中浮层
                if let brightness = brightnessHUD {
                    HUDIndicator(icon: "sun.max.fill", value: brightness)
                }
                if let volume = volumeHUD {
                    HUDIndicator(icon: "speaker.wave.3.fill", value: volume)
                }
                
                // 6. 断点续播 Toast
                if let tip = vodPlayer.resumeTip {
                    VStack {
                        HStack(spacing: 12) {
                            Text(tip)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(.white)
                            Button("重新开始") {
                                vodPlayer.seek(to: 0)
                                vodPlayer.resumeTip = nil
                            }
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(Color(red: 0.73, green: 0.52, blue: 0.98))
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Color.black.opacity(0.8))
                        .cornerRadius(20)
                        .padding(.top, 50)
                        
                        Spacer()
                    }
                }
                
                // 7. 播放结束全屏重播大按钮
                if vodPlayer.isEnded {
                    ZStack {
                        Color.black.opacity(0.65).ignoresSafeArea()
                        VStack(spacing: 12) {
                            Button(action: { vodPlayer.play() }) {
                                ZStack {
                                    Circle().fill(Color.white.opacity(0.2)).frame(width: 76, height: 76)
                                    Image(systemName: "arrow.counterclockwise")
                                        .font(.system(size: 32, weight: .bold))
                                        .foregroundColor(.white)
                                }
                            }
                            Text("重新播放")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.white)
                        }
                    }
                }
                
                // 8. 沉浸 Overlay 控制栏 (未锁屏时显示)
                if showControls && !isLocked {
                    // 顶栏
                    VStack {
                        HStack {
                            if let onBack = onBackClick {
                                Button(action: onBack) {
                                    Image(systemName: "chevron.left")
                                        .font(.system(size: 18, weight: .bold))
                                        .foregroundColor(.white)
                                        .padding(10)
                                        .background(Color.black.opacity(0.5))
                                        .clipShape(Circle())
                                }
                            }
                            Text(title)
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(.white)
                                .lineLimit(1)
                            Spacer()
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 16)
                        
                        Spacer()
                        
                        // 底栏控制
                        VStack(spacing: 8) {
                            // 进度条与时间气泡
                            HStack(spacing: 12) {
                                Text(formatTime(isScrubbing ? dragPositionSec : vodPlayer.currentPositionSec))
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundColor(.white)
                                
                                Slider(
                                    value: Binding(
                                        get: { isScrubbing ? dragPositionSec : vodPlayer.currentPositionSec },
                                        set: { dragPositionSec = $0 }
                                    ),
                                    in: 0...max(vodPlayer.durationSec, 1.0),
                                    onEditingChanged: { editing in
                                        isScrubbing = editing
                                        if !editing {
                                            vodPlayer.seek(to: dragPositionSec)
                                        }
                                    }
                                )
                                .accentColor(Color(red: 0.73, green: 0.52, blue: 0.98))
                                
                                Text(formatTime(vodPlayer.durationSec))
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundColor(.white.opacity(0.7))
                            }
                            
                            // 快捷按钮栏
                            HStack(spacing: 20) {
                                Button(action: { vodPlayer.togglePlayPause() }) {
                                    Image(systemName: vodPlayer.isPlaying ? "pause.fill" : "play.fill")
                                        .font(.system(size: 20))
                                        .foregroundColor(.white)
                                }
                                
                                Spacer()
                                
                                // 画质切换
                                Menu {
                                    ForEach(VideoQuality.allCases) { q in
                                        Button(q.rawValue) {
                                            vodPlayer.setQuality(q)
                                        }
                                    }
                                } label: {
                                    Text(vodPlayer.currentQuality.rawValue)
                                        .font(.system(size: 13, weight: .bold))
                                        .foregroundColor(.white)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(Color.white.opacity(0.2))
                                        .cornerRadius(6)
                                }
                                
                                // 字幕开关
                                Button(action: { isSubtitleOn.toggle() }) {
                                    Text("CC")
                                        .font(.system(size: 13, weight: .bold))
                                        .foregroundColor(isSubtitleOn ? Color(red: 0.73, green: 0.52, blue: 0.98) : .gray)
                                }
                                
                                // 弹幕开关
                                Button(action: { isDanmakuOn.toggle() }) {
                                    Image(systemName: isDanmakuOn ? "bubble.left.and.bubble.right.fill" : "bubble.left.and.bubble.right")
                                        .foregroundColor(isDanmakuOn ? Color(red: 0.73, green: 0.52, blue: 0.98) : .gray)
                                }
                            }
                        }
                        .padding(16)
                        .background(
                            LinearGradient(
                                colors: [.clear, .black.opacity(0.85)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                    }
                }
                
                // 9. 左侧悬浮锁屏键
                if showControls || isLocked {
                    HStack {
                        Button(action: { isLocked.toggle() }) {
                            Image(systemName: isLocked ? "lock.fill" : "lock.open.fill")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(isLocked ? .yellow : .white)
                                .padding(12)
                                .background(Color.black.opacity(0.6))
                                .clipShape(Circle())
                        }
                        .padding(.leading, 16)
                        Spacer()
                    }
                }
            }
            .contentShape(Rectangle())
            // 长按 2.0x 极速快进
            .gesture(
                LongPressGesture(minimumDuration: 0.4)
                    .onEnded { _ in
                        guard !isLocked else { return }
                        vodPlayer.startFastForward()
                    }
            )
            // 左右屏滑动调亮度/音量与单击显隐
            .simultaneousGesture(
                DragGesture()
                    .onChanged { value in
                        guard !isLocked else { return }
                        let isLeft = value.startLocation.x < size.width / 2
                        let delta = -value.translation.height / size.height
                        
                        if isLeft {
                            let newB = min(max(Double(UIScreen.main.brightness) + Double(delta) * 0.05, 0), 1)
                            UIScreen.main.brightness = CGFloat(newB)
                            brightnessHUD = newB
                        } else {
                            let newV = min(max(0.5 + Double(delta) * 0.05, 0), 1)
                            volumeHUD = newV
                        }
                    }
                    .onEnded { _ in
                        vodPlayer.stopFastForward()
                        brightnessHUD = nil
                        volumeHUD = nil
                    }
            )
            .onTapGesture {
                withAnimation(.easeInOut(duration: 0.2)) {
                    showControls.toggle()
                }
            }
        }
        .onAppear {
            vodPlayer.load(urlString: videoUrl)
        }
    }
    
    private func formatTime(_ sec: Double) -> String {
        let total = max(Int(sec), 0)
        let m = total / 60
        let s = total % 60
        return String(format: "%02d:%02d", m, s)
    }
}

private struct HUDIndicator: View {
    let icon: String
    let value: Double
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 28))
                .foregroundColor(.white)
            ProgressView(value: value, total: 1.0)
                .progressViewStyle(LinearProgressViewStyle(tint: .white))
                .frame(width: 80)
        }
        .padding(16)
        .background(Color.black.opacity(0.75))
        .cornerRadius(12)
    }
}
#endif

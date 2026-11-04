import SwiftUI
import AVFoundation
#if canImport(UIKit)
import UIKit

/// 底层 AVPlayerLayer 宿主视图 (UIViewRepresentable)
public struct AVPlayerLayerView: UIViewRepresentable {
    public let player: AVPlayer
    public var videoGravity: AVLayerVideoGravity = .resizeAspectFill
    
    public init(player: AVPlayer, videoGravity: AVLayerVideoGravity = .resizeAspectFill) {
        self.player = player
        self.videoGravity = videoGravity
    }
    
    public func makeUIView(context: Context) -> PlayerUIView {
        let view = PlayerUIView()
        view.playerLayer.player = player
        view.playerLayer.videoGravity = videoGravity
        return view
    }
    
    public func updateUIView(_ uiView: PlayerUIView, context: Context) {
        uiView.playerLayer.player = player
        uiView.playerLayer.videoGravity = videoGravity
    }
    
    public class PlayerUIView: UIView {
        public override static var layerClass: AnyClass {
            AVPlayerLayer.self
        }
        
        public var playerLayer: AVPlayerLayer {
            layer as! AVPlayerLayer
        }
    }
}

/// 竖滑 Feed 短视频单页播放组件 (FeedPlayerView)
/// 包含：
/// 1. 两阶段加载视觉 (首帧前封面+200ms防抖Loading，二次缓冲底部GPU呼吸灯)；
/// 2. 单击切换播放/暂停与居中大图标；
/// 3. 双击屏幕弹出大爱心点赞动效；
/// 4. 底部抖音级极细微拖拽进度条。
public struct FeedPlayerView: View {
    public let videoUrl: String
    public let author: String
    public let title: String
    public let coverUrl: String?
    public var isActive: Bool
    
    @ObservedObject private var playerManager = FeedPlayerManager.shared
    @State private var showHeartAnimation = false
    @State private var isLiked = false
    
    public init(
        videoUrl: String,
        author: String,
        title: String,
        coverUrl: String? = nil,
        isActive: Bool = true
    ) {
        self.videoUrl = videoUrl
        self.author = author
        self.title = title
        self.coverUrl = coverUrl
        self.isActive = isActive
    }
    
    public var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            // 1. 视频渲染层
            AVPlayerLayerView(player: playerManager.player)
                .ignoresSafeArea()
            
            // 2. 首帧前封面遮盖或错误提示 (渐隐平滑揭盖)
            if !playerManager.hasRenderedFirstFrame {
                ZStack {
                    Color.black.opacity(0.85)
                    if let err = playerManager.errorMessage {
                        VStack(spacing: 12) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.system(size: 38))
                                .foregroundColor(.yellow)
                            Text(err)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(.white)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 24)
                            Button("点击重试") {
                                playerManager.play(urlString: videoUrl)
                            }
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(Color(red: 0.73, green: 0.52, blue: 0.98))
                            .cornerRadius(16)
                        }
                    } else {
                        VStack(spacing: 12) {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                .scaleEffect(1.3)
                            Text("正在缓冲加载...")
                                .font(.system(size: 12))
                                .foregroundColor(.white.opacity(0.7))
                        }
                    }
                }
                .transition(.opacity.animation(.easeInOut(duration: 0.2)))
            }
            
            // 3. 播放中二次缓冲 (底部紫色脉冲呼吸灯，画面中央 0 遮挡)
            if playerManager.hasRenderedFirstFrame && playerManager.isBuffering {
                VStack {
                    Spacer()
                    BreathingLineView()
                }
                .ignoresSafeArea()
            }
            
            // 4. 暂停时居中大图标
            if !playerManager.isPlaying {
                ZStack {
                    Circle()
                        .fill(Color.black.opacity(0.55))
                        .frame(width: 72, height: 72)
                    Image(systemName: "play.fill")
                        .font(.system(size: 36))
                        .foregroundColor(.white.opacity(0.9))
                        .offset(x: 3)
                }
            }
            
            // 5. 双击弹出粉色大爱心
            if showHeartAnimation {
                Image(systemName: "heart.fill")
                    .font(.system(size: 90))
                    .foregroundColor(Color(red: 1.0, green: 0.22, blue: 0.45))
                    .shadow(color: Color.pink.opacity(0.6), radius: 10, x: 0, y: 0)
                    .transition(.scale(scale: 0.2).combined(with: .opacity))
            }
            
            // 6. 抖音风格底部作者与标题信息
            VStack(alignment: .leading, spacing: 6) {
                Spacer()
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(author)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                    Text(title)
                        .font(.system(size: 14))
                        .foregroundColor(.white.opacity(0.85))
                        .lineLimit(2)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 28)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    LinearGradient(
                        colors: [.clear, .black.opacity(0.85)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            }
            .ignoresSafeArea(edges: .bottom)
            
            // 7. 抖音级底部微型拖拽进度条
            VStack {
                Spacer()
                FeedMicroProgressBar(
                    currentPositionSec: playerManager.currentPositionSec,
                    bufferedPositionSec: playerManager.bufferedPositionSec,
                    durationSec: playerManager.durationSec,
                    onSeekTo: { targetSec in
                        playerManager.seek(to: targetSec)
                    }
                )
            }
            .ignoresSafeArea(edges: .bottom)
        }
        .contentShape(Rectangle())
        .onTapGesture(count: 2) {
            // 双击点赞
            isLiked = true
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                showHeartAnimation = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                withAnimation(.easeOut(duration: 0.2)) {
                    showHeartAnimation = false
                }
            }
        }
        .onTapGesture(count: 1) {
            // 单击播放 / 暂停
            playerManager.togglePlayPause()
        }
        .onAppear {
            if isActive {
                playerManager.play(urlString: videoUrl)
            }
        }
        .onChange(of: isActive) { active in
            if active {
                playerManager.play(urlString: videoUrl)
            }
        }
    }
}
#endif

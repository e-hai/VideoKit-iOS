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
/// 拥有专属独立的 FeedItemPlayer 播放内核与状态进度，彻底隔离各页面播放进度
public struct FeedPlayerView: View {
    public let index: Int
    public let videoUrl: String
    public let author: String
    public let title: String
    public let coverUrl: String?
    public var isActive: Bool
    
    @ObservedObject public var itemPlayer: FeedItemPlayer
    @State private var showHeartAnimation = false
    @State private var isLiked = false
    
    public init(
        index: Int,
        videoUrl: String,
        author: String,
        title: String,
        coverUrl: String? = nil,
        isActive: Bool = false
    ) {
        self.index = index
        self.videoUrl = videoUrl
        self.author = author
        self.title = title
        self.coverUrl = coverUrl
        self.isActive = isActive
        self.itemPlayer = FeedPlayerPool.shared.player(for: index, videoUrl: videoUrl)
    }
    
    public var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            // 1. 专属独立视频渲染层
            AVPlayerLayerView(player: itemPlayer.player)
                .ignoresSafeArea()
            
            // 2. 首帧前封面遮盖或错误提示 (渐隐平滑揭盖)
            if !itemPlayer.hasRenderedFirstFrame {
                ZStack {
                    Color.black.opacity(0.85)
                    if let err = itemPlayer.errorMessage {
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
                                itemPlayer.play()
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
            if itemPlayer.hasRenderedFirstFrame && itemPlayer.isBuffering {
                VStack {
                    Spacer()
                    BreathingLineView()
                }
                .ignoresSafeArea()
            }
            
            // 4. 暂停时居中大图标
            if !itemPlayer.isPlaying {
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
            
            // 7. 抖音级底部微型拖拽进度条 (绑定本视频专属进度)
            VStack {
                Spacer()
                FeedMicroProgressBar(
                    currentPositionSec: itemPlayer.currentPositionSec,
                    bufferedPositionSec: itemPlayer.bufferedPositionSec,
                    durationSec: itemPlayer.durationSec,
                    onSeekTo: { targetSec in
                        itemPlayer.seek(to: targetSec)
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
            itemPlayer.togglePlayPause()
        }
        .onAppear {
            if isActive {
                FeedPlayerPool.shared.activate(index: index, videoUrl: videoUrl)
            } else {
                itemPlayer.prepare()
            }
        }
        .onChange(of: isActive) { active in
            if active {
                FeedPlayerPool.shared.activate(index: index, videoUrl: videoUrl)
            } else {
                itemPlayer.pause()
            }
        }
    }
}
#endif

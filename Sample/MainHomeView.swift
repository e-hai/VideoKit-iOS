import SwiftUI

public enum AppScreen: Hashable {
    case home
    case feed
    case vod
    case clip
}

public struct MainHomeView: View {
    @State private var currentScreen: AppScreen = .home
    
    public init() {}
    
    public var body: some View {
        ZStack {
            Color(red: 0.06, green: 0.07, blue: 0.09).ignoresSafeArea()
            
            switch currentScreen {
            case .home:
                homeContent
            case .feed:
                FeedScreen(onBackClick: { currentScreen = .home })
            case .vod:
                VodScreen(onBackClick: { currentScreen = .home })
            case .clip:
                ClipScreen(onBackClick: { currentScreen = .home })
            }
        }
    }
    
    private var homeContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header
                VStack(alignment: .leading, spacing: 6) {
                    Text("VideoKit 🎬")
                        .font(.system(size: 28, weight: .black))
                        .foregroundColor(.white)
                    Text("工业级 iOS 音视频解决方案 (SwiftUI + AVFoundation)")
                        .font(.system(size: 14))
                        .foregroundColor(.gray)
                }
                .padding(.top, 40)
                .padding(.horizontal, 20)
                
                // 功能卡片
                VStack(spacing: 16) {
                    FeatureCard(
                        title: "1. 竖滑短视频流 (Feed)",
                        subtitle: "双向预加载队列 · 0ms 闪电秒播 · 抖音级微型拖拽进度条 · 二次缓冲底部呼吸灯",
                        icon: "play.rectangle.on.rectangle.fill",
                        gradient: [Color(red: 0.45, green: 0.25, blue: 0.95), Color(red: 0.25, green: 0.12, blue: 0.65)]
                    ) {
                        currentScreen = .feed
                    }
                    
                    FeatureCard(
                        title: "2. 沉浸式长视频点播 (VOD)",
                        subtitle: "7大工业级体验 · 全自研 Overlay · 双侧滑动手势 · 2X 极速快进 · 60fps 弹幕 · 双语 CC · 锁屏",
                        icon: "tv.fill",
                        gradient: [Color(red: 0.15, green: 0.55, blue: 0.95), Color(red: 0.08, green: 0.30, blue: 0.65)]
                    ) {
                        currentScreen = .vod
                    }
                    
                    FeatureCard(
                        title: "3. 视频编辑与调参 (Clip)",
                        subtitle: "可视化时间轴胶卷与波形轨 · 毫秒级双向裁剪 · 6 大电影级滤镜 · 色彩无级调节",
                        icon: "scissors.badge.ellipsis",
                        gradient: [Color(red: 0.95, green: 0.35, blue: 0.45), Color(red: 0.65, green: 0.15, blue: 0.25)]
                    ) {
                        currentScreen = .clip
                    }
                }
                .padding(.horizontal, 20)
                
                // 底部说明
                VStack(spacing: 6) {
                    Text("VideoKit for iOS v1.0.0")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.gray.opacity(0.8))
                    Text("基于 AVFoundation + SwiftUI + Metal 原生架构构建")
                        .font(.system(size: 11))
                        .foregroundColor(.gray.opacity(0.6))
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 30)
            }
        }
    }
}

private struct FeatureCard: View {
    let title: String
    let subtitle: String
    let icon: String
    let gradient: [Color]
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    ZStack {
                        Circle().fill(Color.white.opacity(0.2)).frame(width: 36, height: 36)
                        Image(systemName: icon)
                            .foregroundColor(.white)
                            .font(.system(size: 16, weight: .bold))
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .foregroundColor(.white.opacity(0.7))
                        .font(.system(size: 14, weight: .bold))
                }
                
                Text(title)
                    .font(.system(size: 17, weight: .bold))
                    .foregroundColor(.white)
                
                Text(subtitle)
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.8))
                    .multilineTextAlignment(.leading)
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                LinearGradient(colors: gradient, startPoint: .topLeading, endPoint: .bottomTrailing)
            )
            .cornerRadius(18)
            .shadow(color: gradient[0].opacity(0.4), radius: 8, x: 0, y: 4)
        }
    }
}

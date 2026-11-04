import SwiftUI
import VideoKit

public struct FeedScreen: View {
    public var onBackClick: () -> Void
    
    @State private var currentIndex: Int = 0
    private let videoList = SampleMediaCatalog.feedSources
    
    public init(onBackClick: @escaping () -> Void) {
        self.onBackClick = onBackClick
    }
    
    public var body: some View {
        ZStack(alignment: .topLeading) {
            Color.black.ignoresSafeArea()
            
            // 🚀 抖音/快手级真正上下竖滑分页容器 (VerticalPagerView)
            VerticalPagerView(
                data: videoList,
                currentIndex: $currentIndex,
                onPageSettled: { settledIndex in
                    guard videoList.indices.contains(settledIndex) else { return }
                    let item = videoList[settledIndex]
                    // 1. 沉降定格时激活当前视频起播，并自动暂停其他所有页面视频
                    FeedPlayerPool.shared.activate(index: settledIndex, videoUrl: item.url)
                    
                    // 2. 触发工业级双向预加载队列 (上下双向秒播)
                    let urls = videoList.map { $0.url }
                    PreloadQueue.shared.preloadBidirectional(
                        currentIndex: settledIndex,
                        urls: urls
                    )
                }
            ) { index, item in
                FeedPlayerView(
                    index: index,
                    videoUrl: item.url,
                    author: item.author,
                    title: item.title,
                    isActive: index == currentIndex
                )
            }
            .ignoresSafeArea()
            
            // 顶部悬浮返回键
            Button(action: onBackClick) {
                Image(systemName: "arrow.left")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                    .padding(12)
                    .background(Color.black.opacity(0.5))
                    .clipShape(Circle())
            }
            .padding(.top, 50)
            .padding(.leading, 16)
        }
        .onAppear {
            if let first = videoList.first {
                FeedPlayerPool.shared.activate(index: 0, videoUrl: first.url)
            }
            let urls = videoList.map { $0.url }
            PreloadQueue.shared.preloadBidirectional(
                currentIndex: 0,
                urls: urls
            )
        }
        .onDisappear {
            FeedPlayerPool.shared.pauseAll()
        }
    }
}

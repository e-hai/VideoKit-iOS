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
            
            // 🚀 抖音/快手级真正的上下竖滑分页容器 (VerticalPagerView)
            VerticalPagerView(
                data: videoList,
                currentIndex: $currentIndex,
                onPageSettled: { settledIndex in
                    // 页面真正沉降定格时触发双向预加载队列
                    let urls = videoList.map { $0.url }
                    PreloadQueue.shared.preloadBidirectional(
                        currentIndex: settledIndex,
                        urls: urls
                    )
                }
            ) { index, item in
                FeedPlayerView(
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
            let urls = videoList.map { $0.url }
            PreloadQueue.shared.preloadBidirectional(
                currentIndex: 0,
                urls: urls
            )
        }
    }
}

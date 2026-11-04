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
            
            // 竖滑页面切换器
            TabView(selection: $currentIndex) {
                ForEach(0..<videoList.count, id: \.self) { index in
                    let item = videoList[index]
                    FeedPlayerView(
                        videoUrl: item.url,
                        author: item.author,
                        title: item.title
                    )
                    .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .ignoresSafeArea()
            .onChange(of: currentIndex) { newIndex in
                // 🚀 触发工业级双向预加载队列：上下双向智能预拉取
                let urls = videoList.map { $0.url }
                PreloadQueue.shared.preloadBidirectional(
                    currentIndex: newIndex,
                    urls: urls
                )
            }
            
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

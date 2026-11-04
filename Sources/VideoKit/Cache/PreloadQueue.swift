import Foundation

/// 双向预加载队列控制器 (PreloadQueue)
public final class PreloadQueue {
    public static let shared = PreloadQueue()
    
    private init() {}
    
    /// 执行双向预拉取
    public func preloadBidirectional(
        currentIndex: Int,
        urls: [String],
        bytes: Int64 = 2 * 1024 * 1024
    ) {
        let prevUrl = (currentIndex > 0 && currentIndex - 1 < urls.count) ? urls[currentIndex - 1] : nil
        let nextUrl = (currentIndex + 1 < urls.count) ? urls[currentIndex + 1] : nil
        
        VideoCacheManager.shared.preloadBidirectional(
            prevUrl: prevUrl,
            nextUrl: nextUrl,
            bytes: bytes
        )
    }
}

import SwiftUI
import VideoKit

public struct VodScreen: View {
    public var onBackClick: () -> Void
    private let item = SampleMediaCatalog.vodPreview
    
    public init(onBackClick: @escaping () -> Void) {
        self.onBackClick = onBackClick
    }
    
    public var body: some View {
        VodPlayerView(
            videoUrl: item.url,
            title: item.title,
            onBackClick: onBackClick
        )
    }
}

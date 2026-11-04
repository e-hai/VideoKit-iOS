import SwiftUI

/// 单条弹幕实体
public struct DanmakuItem: Identifiable, Sendable {
    public let id = UUID()
    public let text: String
    public let color: Color
    public let trackIndex: Int
    public let speed: Double
    
    public init(text: String, color: Color = .white, trackIndex: Int = 0, speed: Double = 6.0) {
        self.text = text
        self.color = color
        self.trackIndex = trackIndex
        self.speed = speed
    }
}

/// 60fps 高性能防重叠滚动弹幕系统 (DanmakuView)
public struct DanmakuView: View {
    public var isEnabled: Bool
    public var items: [DanmakuItem]
    private let trackCount: Int = 4
    private let trackHeight: CGFloat = 32
    
    public init(isEnabled: Bool = true, items: [DanmakuItem] = []) {
        self.isEnabled = isEnabled
        self.items = items
    }
    
    public var body: some View {
        if !isEnabled {
            EmptyView()
        } else {
            GeometryReader { geometry in
                let screenWidth = geometry.size.width
                
                ZStack(alignment: .topLeading) {
                    ForEach(items) { item in
                        DanmakuTextRow(
                            item: item,
                            screenWidth: screenWidth,
                            trackHeight: trackHeight
                        )
                    }
                }
                .frame(width: screenWidth, height: CGFloat(trackCount) * trackHeight)
                .allowsHitTesting(false)
            }
        }
    }
}

private struct DanmakuTextRow: View {
    let item: DanmakuItem
    let screenWidth: CGFloat
    let trackHeight: CGFloat
    
    @State private var offset: CGFloat = 0
    
    var body: some View {
        Text(item.text)
            .font(.system(size: 14, weight: .bold))
            .foregroundColor(item.color)
            .shadow(color: .black.opacity(0.8), radius: 2, x: 1, y: 1)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color.black.opacity(0.2))
            .cornerRadius(12)
            .offset(x: offset, y: CGFloat(item.trackIndex) * trackHeight)
            .onAppear {
                offset = screenWidth + 50
                withAnimation(.linear(duration: item.speed)) {
                    offset = -200
                }
            }
    }
}

import SwiftUI

/// 抖音 / TikTok 级底部微型拖拽进度条 (FeedMicroProgressBar)
/// 1. 默认状态：屏幕最底部 2pt 极细白色半透明进度线，纯净零视觉遮挡；
/// 2. 交互状态：手指触碰底部热区时，进度条平滑放大变粗至 6pt，浮现白色发光拖拽圆点 (Thumb)；
/// 3. 气泡跟随：手指上方实时浮现磨砂黑圆角时间胶囊气泡 (如 00:15 / 00:45)；
/// 4. 手指释放：平滑 Seek 到目标位置并瞬间恢复 2pt 极简线。
public struct FeedMicroProgressBar: View {
    public var currentPositionSec: Double
    public var bufferedPositionSec: Double
    public var durationSec: Double
    public var onSeekTo: (Double) -> Void
    
    @State private var isDragging: Bool = false
    @State private var dragProgressRatio: Double = 0.0
    @State private var touchXPos: CGFloat = 0.0
    
    public init(
        currentPositionSec: Double,
        bufferedPositionSec: Double,
        durationSec: Double,
        onSeekTo: @escaping (Double) -> Void
    ) {
        self.currentPositionSec = currentPositionSec
        self.bufferedPositionSec = bufferedPositionSec
        self.durationSec = durationSec
        self.onSeekTo = onSeekTo
    }
    
    private var normalProgress: Double {
        guard durationSec > 0 else { return 0 }
        return min(max(currentPositionSec / durationSec, 0), 1)
    }
    
    private var bufferProgress: Double {
        guard durationSec > 0 else { return 0 }
        return min(max(bufferedPositionSec / durationSec, 0), 1)
    }
    
    private var activeProgress: Double {
        isDragging ? dragProgressRatio : normalProgress
    }
    
    private var displayedTimeSec: Double {
        isDragging ? (dragProgressRatio * durationSec) : currentPositionSec
    }
    
    public var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let barHeight: CGFloat = isDragging ? 6 : 2
            let thumbRadius: CGFloat = isDragging ? 6 : 0
            
            ZStack(alignment: .bottomLeading) {
                // 1. 手指跟随的高保真时间胶囊气泡 (HUD Bubble)
                if isDragging {
                    let bubbleWidth: CGFloat = 120
                    let targetX = min(max(touchXPos - bubbleWidth / 2, 16), max(width - bubbleWidth - 16, 16))
                    
                    Text("\(formatTime(displayedTimeSec)) / \(formatTime(durationSec))")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.black.opacity(0.85))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .offset(x: targetX, y: -40)
                        .transition(.opacity.animation(.easeInOut(duration: 0.15)))
                }
                
                // 2. 进度条容器与背景槽
                ZStack(alignment: .leading) {
                    // 背景底槽
                    RoundedRectangle(cornerRadius: barHeight / 2)
                        .fill(Color.white.opacity(0.25))
                        .frame(width: width, height: barHeight)
                    
                    // 缓冲条
                    if bufferProgress > 0 {
                        RoundedRectangle(cornerRadius: barHeight / 2)
                            .fill(Color.white.opacity(0.45))
                            .frame(width: CGFloat(bufferProgress) * width, height: barHeight)
                    }
                    
                    // 播放/拖拽进度条 (高亮纯白)
                    RoundedRectangle(cornerRadius: barHeight / 2)
                        .fill(Color.white.opacity(0.95))
                        .frame(width: CGFloat(activeProgress) * width, height: barHeight)
                    
                    // 拖拽高光白圆点 Thumb
                    if thumbRadius > 0 {
                        let thumbX = min(max(CGFloat(activeProgress) * width, thumbRadius), width - thumbRadius)
                        Circle()
                            .fill(Color.white)
                            .frame(width: thumbRadius * 2, height: thumbRadius * 2)
                            .shadow(color: Color.white.opacity(0.6), radius: 4, x: 0, y: 0)
                            .position(x: thumbX, y: barHeight / 2)
                    }
                }
                .frame(height: barHeight)
                .animation(.easeInOut(duration: 0.18), value: isDragging)
            }
            .frame(width: width, height: 36, alignment: .bottom) // 扩大触控热区至 36pt
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        isDragging = true
                        touchXPos = value.location.x
                        dragProgressRatio = min(max(Double(value.location.x / width), 0.0), 1.0)
                    }
                    .onEnded { value in
                        let finalRatio = min(max(Double(value.location.x / width), 0.0), 1.0)
                        onSeekTo(finalRatio * durationSec)
                        isDragging = false
                    }
            )
        }
        .frame(height: 36)
    }
    
    private func formatTime(_ seconds: Double) -> String {
        let total = max(Int(seconds), 0)
        let m = total / 60
        let s = total % 60
        return String(format: "%02d:%02d", m, s)
    }
}

import SwiftUI

/// 精致可视化视频剪辑时间轴波形/胶卷轨 Canvas 控件 (TimelineTrackVisualizer)
public struct TimelineTrackVisualizer: View {
    public var trimRange: ClosedRange<Double>
    public var duration: Double
    public var primaryColor: Color = Color(red: 0.73, green: 0.52, blue: 0.98)
    
    public init(
        trimRange: ClosedRange<Double>,
        duration: Double,
        primaryColor: Color = Color(red: 0.73, green: 0.52, blue: 0.98)
    ) {
        self.trimRange = trimRange
        self.duration = max(duration, 1.0)
        self.primaryColor = primaryColor
    }
    
    public var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let height = geometry.size.height
            let barCount = 40
            let barGap = width / CGFloat(barCount)
            let handleWidth: CGFloat = 4
            
            ZStack(alignment: .leading) {
                // 1. 背景音频波形柱与胶卷块
                HStack(spacing: barGap * 0.35) {
                    ForEach(0..<barCount, id: \.self) { i in
                        let factor = 0.3 + CGFloat(i % 5) * 0.14
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color.gray.opacity(0.35))
                            .frame(width: barGap * 0.65, height: min(height * factor, height))
                    }
                }
                .frame(width: width, height: height)
                
                // 2. 剪裁高亮选区 Window
                let startX = CGFloat(trimRange.lowerBound / duration) * width
                let endX = CGFloat(trimRange.upperBound / duration) * width
                let highlightWidth = max(endX - startX, 0)
                
                RoundedRectangle(cornerRadius: 4)
                    .fill(primaryColor.opacity(0.25))
                    .frame(width: highlightWidth, height: height)
                    .offset(x: startX)
                
                // 3. 左右边界 Handle 线
                Rectangle()
                    .fill(primaryColor)
                    .frame(width: handleWidth, height: height)
                    .offset(x: startX)
                
                Rectangle()
                    .fill(primaryColor)
                    .frame(width: handleWidth, height: height)
                    .offset(x: max(endX - handleWidth, 0))
            }
        }
        .frame(height: 38)
    }
}

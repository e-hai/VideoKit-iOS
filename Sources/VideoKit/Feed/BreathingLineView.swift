import SwiftUI

/// 底部 GPU 硬件加速脉冲呼吸线 (用于视频播放中二次卡顿缓冲，保持中央画面 0 遮挡)
public struct BreathingLineView: View {
    @State private var isBreathing = false
    public var height: CGFloat = 3
    public var color: Color = Color(red: 0.73, green: 0.52, blue: 0.98) // 微光亮紫
    
    public init(height: CGFloat = 3, color: Color = Color(red: 0.73, green: 0.52, blue: 0.98)) {
        self.height = height
        self.color = color
    }
    
    public var body: some View {
        Rectangle()
            .fill(
                LinearGradient(
                    colors: [color.opacity(0.3), color, color.opacity(0.3)],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .frame(height: height)
            .opacity(isBreathing ? 1.0 : 0.2)
            .shadow(color: color.opacity(0.8), radius: 6, x: 0, y: 0)
            .onAppear {
                withAnimation(
                    Animation.easeInOut(duration: 0.8)
                        .repeatForever(autoreverses: true)
                ) {
                    isBreathing = true
                }
            }
    }
}

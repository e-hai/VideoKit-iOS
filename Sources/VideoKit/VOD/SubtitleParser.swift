import SwiftUI

/// 双语字幕项
public struct SubtitleItem: Identifiable, Sendable {
    public let id = UUID()
    public let startTime: Double
    public let endTime: Double
    public let primaryText: String
    public let secondaryText: String?
    
    public init(startTime: Double, endTime: Double, primaryText: String, secondaryText: String? = nil) {
        self.startTime = startTime
        self.endTime = endTime
        self.primaryText = primaryText
        self.secondaryText = secondaryText
    }
}

/// 影视级双语字幕/CC渲染器
public struct SubtitleOverlayView: View {
    public var currentSubtitle: SubtitleItem?
    
    public init(currentSubtitle: SubtitleItem? = nil) {
        self.currentSubtitle = currentSubtitle
    }
    
    public var body: some View {
        if let sub = currentSubtitle {
            VStack(spacing: 2) {
                Text(sub.primaryText)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                    .shadow(color: .black, radius: 2, x: 0, y: 1)
                
                if let sec = sub.secondaryText, !sec.isEmpty {
                    Text(sec)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(Color.yellow.opacity(0.95))
                        .multilineTextAlignment(.center)
                        .shadow(color: .black, radius: 2, x: 0, y: 1)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 6)
            .background(Color.black.opacity(0.6))
            .cornerRadius(8)
            .padding(.bottom, 60)
        }
    }
}

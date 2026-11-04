import SwiftUI
import VideoKit
import AVKit

public enum ClipTabItem: String, CaseIterable {
    case trim = "裁剪"
    case filter = "滤镜"
    case adjust = "调节"
}

public struct ClipScreen: View {
    public var onBackClick: () -> Void
    
    @State private var selectedTab: ClipTabItem = .trim
    @State private var trimStart: Double = 5.0
    @State private var trimEnd: Double = 45.0
    @State private var selectedFilter: String = "Original"
    @State private var brightness: Float = 0.5
    @State private var contrast: Float = 0.5
    @State private var saturation: Float = 0.5
    
    private let videoItem = SampleMediaCatalog.clipPreview
    private let totalDuration: Double = 60.0
    private let engine = ClipEngine()
    
    public init(onBackClick: @escaping () -> Void) {
        self.onBackClick = onBackClick
    }
    
    public var body: some View {
        VStack(spacing: 0) {
            // 顶栏
            HStack {
                Button(action: onBackClick) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                }
                Spacer()
                Text("剪辑 Clip (Timeline Track)")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                Spacer()
                Button(action: {
                    engine.updateParams(
                        ClipParams(
                            trimStartSec: trimStart,
                            trimEndSec: trimEnd,
                            filterName: selectedFilter,
                            brightness: brightness,
                            contrast: contrast,
                            saturation: saturation
                        )
                    )
                    onBackClick()
                }) {
                    Image(systemName: "checkmark")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(Color(red: 0.73, green: 0.52, blue: 0.98))
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(Color(red: 0.06, green: 0.07, blue: 0.09))
            
            // 上半部：实时视频预览与参数面板
            ZStack(alignment: .topLeading) {
                Color.black
                
                // 占位预览层
                VStack {
                    Spacer()
                    Image(systemName: "film")
                        .font(.system(size: 48))
                        .foregroundColor(.gray.opacity(0.6))
                    Text(videoItem.title)
                        .font(.system(size: 13))
                        .foregroundColor(.gray)
                        .padding(.top, 8)
                    Spacer()
                }
                .frame(maxWidth: .infinity)
                
                // 左上角悬浮状态
                VStack(alignment: .leading, spacing: 4) {
                    Text("Filter: \(selectedFilter)")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.white)
                    Text("Trim: \(Int(trimStart))s - \(Int(trimEnd))s")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(Color(red: 0.73, green: 0.52, blue: 0.98))
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.black.opacity(0.65))
                .cornerRadius(12)
                .padding(16)
                
                // 右上角实时调参仪表板
                if selectedTab == .adjust {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("☀️ Brightness: \(Int(brightness * 100))%")
                        Text("🌗 Contrast: \(Int(contrast * 100))%")
                        Text("🎨 Saturation: \(Int(saturation * 100))%")
                    }
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.black.opacity(0.75))
                    .cornerRadius(10)
                    .frame(maxWidth: .infinity, alignment: .topTrailing)
                    .padding(16)
                }
            }
            .frame(maxHeight: .infinity)
            
            // 下半部：剪辑控制底板
            VStack(spacing: 16) {
                // Tab 选择
                HStack(spacing: 40) {
                    TabButton(title: "裁剪", icon: "scissors", isSelected: selectedTab == .trim) {
                        selectedTab = .trim
                    }
                    TabButton(title: "滤镜", icon: "camera.filters", isSelected: selectedTab == .filter) {
                        selectedTab = .filter
                    }
                    TabButton(title: "调节", icon: "slider.horizontal.3", isSelected: selectedTab == .adjust) {
                        selectedTab = .adjust
                    }
                }
                .padding(.top, 16)
                
                // Tab 内容
                switch selectedTab {
                case .trim:
                    VStack(spacing: 8) {
                        HStack {
                            Text("视频剪裁波形轨")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(.white)
                            Spacer()
                            Text("有效时长: \(Int(trimEnd - trimStart))s")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(Color(red: 0.73, green: 0.52, blue: 0.98))
                        }
                        
                        TimelineTrackVisualizer(
                            trimRange: trimStart...trimEnd,
                            duration: totalDuration
                        )
                        
                        HStack {
                            Text("\(Int(trimStart))s")
                                .font(.system(size: 12))
                                .foregroundColor(.gray)
                            Slider(value: $trimStart, in: 0...trimEnd - 1)
                                .accentColor(Color(red: 0.73, green: 0.52, blue: 0.98))
                            Slider(value: $trimEnd, in: trimStart + 1...totalDuration)
                                .accentColor(Color(red: 0.73, green: 0.52, blue: 0.98))
                            Text("\(Int(trimEnd))s")
                                .font(.system(size: 12))
                                .foregroundColor(.gray)
                        }
                    }
                    .padding(.horizontal, 20)
                    
                case .filter:
                    let filters = ["Original", "Vivid", "Warm", "Mono", "Cyberpunk", "Vintage"]
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(filters, id: \.self) { f in
                                let isSel = selectedFilter == f
                                Text(f)
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(.white)
                                    .frame(width: 75, height: 50)
                                    .background(isSel ? Color(red: 0.73, green: 0.52, blue: 0.98) : Color(red: 0.17, green: 0.20, blue: 0.25))
                                    .cornerRadius(10)
                                    .onTapGesture {
                                        selectedFilter = f
                                    }
                            }
                        }
                        .padding(.horizontal, 20)
                    }
                    
                case .adjust:
                    VStack(spacing: 12) {
                        AdjustRow(title: "亮度", value: Binding(get: { Double(brightness) }, set: { brightness = Float($0) }))
                        AdjustRow(title: "对比度", value: Binding(get: { Double(contrast) }, set: { contrast = Float($0) }))
                        AdjustRow(title: "饱和度", value: Binding(get: { Double(saturation) }, set: { saturation = Float($0) }))
                    }
                    .padding(.horizontal, 20)
                }
            }
            .frame(height: 200)
            .background(Color(red: 0.12, green: 0.13, blue: 0.16))
            .cornerRadius(24)
        }
        .background(Color(red: 0.06, green: 0.07, blue: 0.09).ignoresSafeArea())
    }
}

private struct TabButton: View {
    let title: String
    let icon: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                ZStack {
                    Circle()
                        .fill(isSelected ? Color(red: 0.73, green: 0.52, blue: 0.98) : Color(red: 0.17, green: 0.20, blue: 0.25))
                        .frame(width: 44, height: 44)
                    Image(systemName: icon)
                        .font(.system(size: 18))
                        .foregroundColor(.white)
                }
                Text(title)
                    .font(.system(size: 12))
                    .foregroundColor(isSelected ? .white : .gray)
            }
        }
    }
}

private struct AdjustRow: View {
    let title: String
    @Binding var value: Double
    
    var body: some View {
        HStack {
            Text(title)
                .font(.system(size: 12))
                .foregroundColor(.white)
                .frame(width: 50, alignment: .leading)
            Slider(value: $value, in: 0...1)
                .accentColor(Color(red: 0.73, green: 0.52, blue: 0.98))
        }
    }
}

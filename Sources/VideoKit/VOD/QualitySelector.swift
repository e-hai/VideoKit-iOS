import Foundation

/// 视频画质档位枚举
public enum VideoQuality: String, CaseIterable, Identifiable, Sendable {
    case auto = "Auto"
    case fhd1080 = "1080P"
    case hd720 = "720P"
    case sd480 = "480P"
    
    public var id: String { rawValue }
    
    public var bitrateLimit: Double? {
        switch self {
        case .auto: return nil
        case .fhd1080: return 8_000_000
        case .hd720: return 3_500_000
        case .sd480: return 1_200_000
        }
    }
}

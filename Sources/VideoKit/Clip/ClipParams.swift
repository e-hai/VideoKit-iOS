import Foundation

/// 剪辑参数配置模型
public struct ClipParams: Sendable {
    public var trimStartSec: Double
    public var trimEndSec: Double
    public var filterName: String
    public var brightness: Float // 0.0 ~ 1.0, 默认 0.5
    public var contrast: Float   // 0.0 ~ 1.0, 默认 0.5
    public var saturation: Float // 0.0 ~ 1.0, 默认 0.5
    
    public init(
        trimStartSec: Double = 0.0,
        trimEndSec: Double = 0.0,
        filterName: String = "Original",
        brightness: Float = 0.5,
        contrast: Float = 0.5,
        saturation: Float = 0.5
    ) {
        self.trimStartSec = trimStartSec
        self.trimEndSec = trimEndSec
        self.filterName = filterName
        self.brightness = brightness
        self.contrast = contrast
        self.saturation = saturation
    }
}

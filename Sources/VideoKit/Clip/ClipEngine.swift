import Foundation
import AVFoundation
import CoreImage

/// 视频剪辑核心引擎 (ClipEngine)
/// 负责参数管理、滤镜合成与异步硬件导出转码
public final class ClipEngine {
    public var currentParams: ClipParams
    
    public init(params: ClipParams = ClipParams()) {
        self.currentParams = params
    }
    
    public func updateParams(_ params: ClipParams) {
        self.currentParams = params
    }
    
    public func applyFilter(_ name: String) {
        self.currentParams.filterName = name
    }
    
    public func updateAdjustments(brightness: Float, contrast: Float, saturation: Float) {
        self.currentParams.brightness = brightness
        self.currentParams.contrast = contrast
        self.currentParams.saturation = saturation
    }
    
    public func getTrimDuration() -> Double {
        return max(currentParams.trimEndSec - currentParams.trimStartSec, 0)
    }
    
    /// 执行时间范围裁剪与转码导出
    public func exportVideo(
        sourceUrl: URL,
        outputUrl: URL,
        completion: @escaping (Result<URL, Error>) -> Void
    ) {
        let asset = AVURLAsset(url: sourceUrl)
        guard let exportSession = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetHighestQuality) else {
            completion(.failure(NSError(domain: "ClipEngine", code: -1, userInfo: [NSLocalizedDescriptionKey: "无法创建导出会话"])))
            return
        }
        
        let start = CMTime(seconds: currentParams.trimStartSec, preferredTimescale: 600)
        let duration = CMTime(seconds: getTrimDuration(), preferredTimescale: 600)
        exportSession.timeRange = CMTimeRange(start: start, duration: duration)
        exportSession.outputURL = outputUrl
        exportSession.outputFileType = .mp4
        exportSession.shouldOptimizeForNetworkUse = true
        
        exportSession.exportAsynchronously {
            DispatchQueue.main.async {
                switch exportSession.status {
                case .completed:
                    completion(.success(outputUrl))
                case .failed:
                    completion(.failure(exportSession.error ?? NSError(domain: "ClipEngine", code: -2, userInfo: nil)))
                case .cancelled:
                    completion(.failure(NSError(domain: "ClipEngine", code: -3, userInfo: [NSLocalizedDescriptionKey: "用户取消导出"])))
                default:
                    break
                }
            }
        }
    }
}

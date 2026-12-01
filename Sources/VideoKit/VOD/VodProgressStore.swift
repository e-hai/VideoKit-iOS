import Foundation

/// 沉浸点播记忆播放 / 断点续播持久化存储器
public final class VodProgressStore {
    public static let shared = VodProgressStore()
    private let userDefaults = UserDefaults.standard
    private let keyPrefix = "com.kit.video.vod.progress."
    private let defaultMinValidPositionSec: Double = 3.0
    
    private init() {}
    
    /// 保存播放断点。当 `positionSec <= 3.0` 时仅忽略本次写入，不清除已有断点；清除断点请显式调用 `clearProgress(for:)`。
    public func saveProgress(for urlString: String, positionSec: Double) {
        saveProgress(for: urlString, positionSec: positionSec, minValidPositionSec: defaultMinValidPositionSec)
    }
    
    /// 保存播放断点（支持自定义最小有效位置阈值）。当 `positionSec <= minValidPositionSec` 时仅忽略本次写入，不清除已有断点。
    public func saveProgress(for urlString: String, positionSec: Double, minValidPositionSec: Double) {
        guard positionSec.isFinite, positionSec > minValidPositionSec else {
            return
        }
        userDefaults.set(positionSec, forKey: keyPrefix + urlString)
    }
    
    public func getProgress(for urlString: String) -> Double {
        return userDefaults.double(forKey: keyPrefix + urlString)
    }
    
    public func clearProgress(for urlString: String) {
        userDefaults.removeObject(forKey: keyPrefix + urlString)
    }
}

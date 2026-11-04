import Foundation

/// 沉浸点播记忆播放 / 断点续播持久化存储器
public final class VodProgressStore {
    public static let shared = VodProgressStore()
    private let userDefaults = UserDefaults.standard
    private let keyPrefix = "com.kit.video.vod.progress."
    
    private init() {}
    
    public func saveProgress(for urlString: String, positionSec: Double) {
        guard positionSec > 3.0 else { // 少于 3 秒不记为有效断点
            clearProgress(for: urlString)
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

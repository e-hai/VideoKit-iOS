import Foundation
import CryptoKit
import AVFoundation

/// 全局 1GB LRU 视频磁盘缓存管理器
/// 支持分片预加载、本地命中秒读、双向预拉取与 LRU 智能淘汰
public final class VideoCacheManager: @unchecked Sendable {
    public static let shared = VideoCacheManager()
    
    private let fileManager = FileManager.default
    private let cacheDirectory: URL
    private let maxCacheSize: Int64 = 1024 * 1024 * 1024 // 1GB LRU
    private let lock = NSRecursiveLock()
    private let preloadQueue: OperationQueue
    
    private init() {
        let paths = fileManager.urls(for: .cachesDirectory, in: .userDomainMask)
        cacheDirectory = paths[0].appendingPathComponent("VideoKitMediaCache", isDirectory: true)
        
        if !fileManager.fileExists(atPath: cacheDirectory.path) {
            try? fileManager.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
        }
        
        preloadQueue = OperationQueue()
        preloadQueue.maxConcurrentOperationCount = 2
        preloadQueue.qualityOfService = .utility
        
        VideoKitLog.i("Cache", "初始化 1GB LRU 磁盘缓存目录: \(cacheDirectory.path)")
    }
    
    private func cacheKey(for urlString: String) -> String {
        let digest = SHA256.hash(data: Data(urlString.utf8))
        return digest.compactMap { String(format: "%02x", $0) }.joined()
    }
    
    /// 将 URL 映射为本地缓存文件路径
    public func cacheFileURL(for urlString: String) -> URL {
        let key = cacheKey(for: urlString)
        let ext = (urlString as NSString).pathExtension
        let fileName = ext.isEmpty ? key : "\(key).\(ext)"
        return cacheDirectory.appendingPathComponent(fileName)
    }
    
    private func completionMarkerURL(for urlString: String) -> URL {
        let key = cacheKey(for: urlString)
        return cacheDirectory.appendingPathComponent("\(key).done")
    }
    
    /// 是否完整下载至本地
    public func isFullyCached(for urlString: String) -> Bool {
        let marker = completionMarkerURL(for: urlString)
        let file = cacheFileURL(for: urlString)
        return fileManager.fileExists(atPath: marker.path) && fileManager.fileExists(atPath: file.path)
    }
    
    /// 获取已缓存的字节数
    public func getCachedBytes(for urlString: String) -> Int64 {
        lock.lock()
        defer { lock.unlock() }
        let fileURL = cacheFileURL(for: urlString)
        guard let attrs = try? fileManager.attributesOfItem(atPath: fileURL.path),
              let size = attrs[.size] as? Int64 else {
            return 0
        }
        return size
    }
    
    /// 检查是否已缓存（至少达到 minBytes）
    public func isCached(for urlString: String, minBytes: Int64 = 1) -> Bool {
        return getCachedBytes(for: urlString) >= minBytes
    }
    
    /// 获取可播放的 URL
    /// 注意：只有完全下载的视频才直接返回本地 file://，以防分片截断导致 AVPlayer 无法读取 MP4 moov 索引
    public func playableURL(for urlString: String) -> URL {
        guard let webURL = URL(string: urlString) else {
            VideoKitLog.w("Cache", "非有效网络 URL，直接尝试文件路径: \(urlString)")
            return URL(fileURLWithPath: urlString)
        }
        
        let localFile = cacheFileURL(for: urlString)
        if isFullyCached(for: urlString) {
            VideoKitLog.i("Cache", "⚡ [Cache HIT] 命中完整本地磁盘缓存: \(localFile.lastPathComponent)")
            return localFile
        }
        
        VideoKitLog.i("Cache", "🌐 [Cache MISS] 使用流媒体在线直连: \(urlString)")
        return webURL
    }
    
    /// 预加载指定视频前 N 字节（默认 2MB）
    public func preload(urlString: String?, bytes: Int64 = 2 * 1024 * 1024) {
        guard let urlString = urlString, let url = URL(string: urlString), !urlString.isEmpty else {
            return
        }
        
        // HLS 流媒体 (.m3u8) 走自带索引切片，不进行裸 Range 二进制切片
        if urlString.contains(".m3u8") {
            VideoKitLog.d("Cache", "HLS 自适应流媒体无需二进制预拉取: \(urlString)")
            return
        }
        
        let localFile = cacheFileURL(for: urlString)
        if getCachedBytes(for: urlString) >= bytes {
            VideoKitLog.d("Cache", "⚡ [Preload SKIP] 已达到预热字节阈值 (\(getCachedBytes(for: urlString)) bytes): \(urlString)")
            return
        }
        
        preloadQueue.addOperation { [weak self] in
            guard let self = self else { return }
            var request = URLRequest(url: url)
            request.setValue("bytes=0-\(bytes - 1)", forHTTPHeaderField: "Range")
            request.timeoutInterval = 10
            
            VideoKitLog.i("Cache", "🚀 [Preload START] 开始后台预热 (\(bytes / 1024 / 1024)MB): \(urlString)")
            
            let semaphore = DispatchSemaphore(value: 0)
            let task = URLSession.shared.dataTask(with: request) { data, response, error in
                defer { semaphore.signal() }
                
                if let httpResp = response as? HTTPURLResponse {
                    guard httpResp.statusCode == 200 || httpResp.statusCode == 206 else {
                        VideoKitLog.w("Cache", "⚠️ [Preload FAILED] HTTP 状态码异常 (\(httpResp.statusCode)): \(urlString)")
                        return
                    }
                }
                
                guard let data = data, error == nil, !data.isEmpty else {
                    VideoKitLog.w("Cache", "⚠️ [Preload ERROR] 网络异常: \(error?.localizedDescription ?? "无数据")")
                    return
                }
                
                self.lock.lock()
                defer { self.lock.unlock() }
                
                if !self.fileManager.fileExists(atPath: localFile.path) {
                    try? data.write(to: localFile)
                } else if let handle = try? FileHandle(forWritingTo: localFile) {
                    defer { try? handle.close() }
                    _ = try? handle.seekToEnd()
                    try? handle.write(contentsOf: data)
                }
                
                VideoKitLog.i("Cache", "✅ [Preload SUCCESS] 预热完成 (\(data.count) bytes 写入): \(urlString)")
                self.trimCacheIfNeeded()
            }
            task.resume()
            _ = semaphore.wait(timeout: .now() + 15)
        }
    }
    
    /// 🚀 工业级双向预加载队列 (Bidirectional Preload Queue)
    public func preloadBidirectional(prevUrl: String?, nextUrl: String?, bytes: Int64 = 2 * 1024 * 1024) {
        if let next = nextUrl, !next.isEmpty {
            preload(urlString: next, bytes: bytes)
        }
        if let prev = prevUrl, !prev.isEmpty {
            preload(urlString: prev, bytes: bytes)
        }
    }
    
    /// LRU 淘汰
    private func trimCacheIfNeeded() {
        guard let contents = try? fileManager.contentsOfDirectory(at: cacheDirectory, includingPropertiesForKeys: [.contentAccessDateKey, .fileSizeKey], options: .skipsHiddenFiles) else {
            return
        }
        
        var totalSize: Int64 = 0
        var files: [(url: URL, date: Date, size: Int64)] = []
        
        for file in contents {
            let res = try? file.resourceValues(forKeys: [.contentAccessDateKey, .fileSizeKey])
            let size = Int64(res?.fileSize ?? 0)
            let date = res?.contentAccessDate ?? Date.distantPast
            totalSize += size
            files.append((url: file, date: date, size: size))
        }
        
        if totalSize > maxCacheSize {
            files.sort { $0.date < $1.date }
            for item in files {
                try? fileManager.removeItem(at: item.url)
                totalSize -= item.size
                if totalSize <= maxCacheSize * 3 / 4 {
                    break
                }
            }
        }
    }
    
    /// 清空全部视频磁盘缓存
    public func clearAllCache() {
        lock.lock()
        defer { lock.unlock() }
        try? fileManager.removeItem(at: cacheDirectory)
        try? fileManager.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
        VideoKitLog.i("Cache", "已清空全部本地磁盘缓存")
    }
}

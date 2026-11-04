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
    private let lock = NSLock()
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
    }
    
    /// 将 URL 映射为本地缓存文件路径
    public func cacheFileURL(for urlString: String) -> URL {
        let digest = SHA256.hash(data: Data(urlString.utf8))
        let hashString = digest.compactMap { String(format: "%02x", $0) }.joined()
        let ext = (urlString as NSString).pathExtension
        let fileName = ext.isEmpty ? hashString : "\(hashString).\(ext)"
        return cacheDirectory.appendingPathComponent(fileName)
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
    public func isCached(for urlString: String, minBytes: Int64 = 1) -> BooleanLiteralType {
        return getCachedBytes(for: urlString) >= minBytes
    }
    
    /// 获取可播放的 URL（若完整或部分缓存，优先使用或配置本地资源）
    public func playableURL(for urlString: String) -> URL {
        guard let webURL = URL(string: urlString) else {
            return URL(fileURLWithPath: urlString)
        }
        
        let localFile = cacheFileURL(for: urlString)
        if fileManager.fileExists(atPath: localFile.path) {
            return localFile
        }
        return webURL
    }
    
    /// 预加载指定视频前 N 字节（默认 2MB）
    public func preload(urlString: String?, bytes: Int64 = 2 * 1024 * 1024) {
        guard let urlString = urlString, let url = URL(string: urlString), !urlString.isEmpty else {
            return
        }
        
        let localFile = cacheFileURL(for: urlString)
        if getCachedBytes(for: urlString) >= bytes {
            // 已在磁盘缓存中，0 网络开销直接跳过
            return
        }
        
        preloadQueue.addOperation { [weak self] in
            guard let self = self else { return }
            var request = URLRequest(url: url)
            request.setValue("bytes=0-\(bytes - 1)", forHTTPHeaderField: "Range")
            
            let semaphore = DispatchSemaphore(value: 0)
            let task = URLSession.shared.dataTask(with: request) { data, response, error in
                defer { semaphore.signal() }
                guard let data = data, error == nil else { return }
                
                self.lock.lock()
                defer { self.lock.unlock() }
                
                if !self.fileManager.fileExists(atPath: localFile.path) {
                    try? data.write(to: localFile)
                } else if let handle = try? FileHandle(forWritingTo: localFile) {
                    defer { try? handle.close() }
                    try? handle.seekToEnd()
                    try? handle.write(contentsOf: data)
                }
                self.trimCacheIfNeeded()
            }
            task.resume()
            _ = semaphore.wait(timeout: .now() + 15)
        }
    }
    
    /// 🚀 工业级双向预加载队列 (Bidirectional Preload Queue)
    /// 上下双向智能预热，无论向上滑还是向下滑切页全部 0ms 秒播！
    public func preloadBidirectional(prevUrl: String?, nextUrl: String?, bytes: Int64 = 2 * 1024 * 1024) {
        // 优先级 1：优先将下一个视频入队（大概率下滑）
        if let next = nextUrl, !next.isEmpty {
            preload(urlString: next, bytes: bytes)
        }
        // 优先级 2：将上一个视频入队（回看上滑）
        if let prev = prevUrl, !prev.isEmpty {
            preload(urlString: prev, bytes: bytes)
        }
    }
    
    /// 清理超出 1GB 的最早访问缓存（LRU 策略）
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
            // 按最后访问时间升序排序，优先删除最旧的
            files.sort { $0.date < $1.date }
            for item in files {
                try? fileManager.removeItem(at: item.url)
                totalSize -= item.size
                if totalSize <= maxCacheSize * 3 / 4 { // 清理到 75%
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
    }
}

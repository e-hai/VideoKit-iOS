import Foundation
import AVFoundation
import Combine

/// Feed 短视频播放管理器 (带复用池、两阶段视觉加载监听与生命周期安全)
public final class FeedPlayerManager: ObservableObject {
    public static let shared = FeedPlayerManager()
    
    @Published public private(set) var isPlaying: Bool = false
    @Published public private(set) var isBuffering: Bool = false
    @Published public private(set) var currentPositionSec: Double = 0.0
    @Published public private(set) var bufferedPositionSec: Double = 0.0
    @Published public private(set) var durationSec: Double = 0.0
    @Published public private(set) var hasRenderedFirstFrame: Bool = false
    
    public private(set) var player: AVPlayer
    private var timeObserverToken: Any?
    private var cancellables = Set<AnyCancellable>()
    private var currentURLString: String?
    
    public init() {
        self.player = AVPlayer()
        self.player.actionAtItemEnd = .none
        
        setupObservers()
    }
    
    private func setupObservers() {
        // 监听播放结束，实现无缝循环
        NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard let self = self,
                  let item = notification.object as? AVPlayerItem,
                  item == self.player.currentItem else { return }
            self.player.seek(to: .zero)
            self.player.play()
        }
        
        // 监听周期时间进度
        let interval = CMTime(seconds: 0.1, preferredTimescale: CMTimeScale(NSEC_PER_SEC))
        timeObserverToken = player.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] time in
            guard let self = self else { return }
            self.currentPositionSec = time.seconds.isFinite ? time.seconds : 0.0
            
            if let currentItem = self.player.currentItem {
                let duration = currentItem.duration.seconds
                self.durationSec = duration.isFinite ? duration : 0.0
                
                if let range = currentItem.loadedTimeRanges.first?.timeRangeValue {
                    let bufferEnd = (range.start + range.duration).seconds
                    self.bufferedPositionSec = bufferEnd.isFinite ? bufferEnd : 0.0
                }
            }
        }
    }
    
    /// 起播指定 URL 视频 (自动结合磁盘缓存)
    public func play(urlString: String) {
        guard currentURLString != urlString else {
            resume()
            return
        }
        
        currentURLString = urlString
        hasRenderedFirstFrame = false
        isBuffering = true
        
        let playURL = VideoCacheManager.shared.playableURL(for: urlString)
        let asset = AVURLAsset(url: playURL)
        let item = AVPlayerItem(asset: asset)
        
        // 监听缓冲状态
        item.publisher(for: \.isPlaybackBufferEmpty)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] isEmpty in
                self?.isBuffering = isEmpty
            }
            .store(in: &cancellables)
        
        item.publisher(for: \.status)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] status in
                if status == .readyToPlay {
                    self?.hasRenderedFirstFrame = true
                    self?.isBuffering = false
                }
            }
            .store(in: &cancellables)
        
        player.replaceCurrentItem(with: item)
        player.play()
        isPlaying = true
    }
    
    public func togglePlayPause() {
        if isPlaying {
            pause()
        } else {
            resume()
        }
    }
    
    public func pause() {
        player.pause()
        isPlaying = false
    }
    
    public func resume() {
        player.play()
        isPlaying = true
    }
    
    public func seek(to seconds: Double) {
        let time = CMTime(seconds: seconds, preferredTimescale: 600)
        player.seek(to: time, toleranceBefore: .zero, toleranceAfter: .zero)
    }
    
    deinit {
        if let token = timeObserverToken {
            player.removeTimeObserver(token)
        }
    }
}

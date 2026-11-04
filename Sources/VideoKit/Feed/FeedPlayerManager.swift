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
    @Published public private(set) var errorMessage: String? = nil
    
    public private(set) var player: AVPlayer
    private var timeObserverToken: Any?
    private var cancellables = Set<AnyCancellable>()
    private var currentURLString: String?
    
    public init() {
        self.player = AVPlayer()
        self.player.actionAtItemEnd = .none
        
        setupAudioSession()
        setupObservers()
    }
    
    private func setupAudioSession() {
        #if os(iOS)
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
            try AVAudioSession.sharedInstance().setActive(true)
            VideoKitLog.i("Feed", "AVAudioSession 配置就绪: .playback")
        } catch {
            VideoKitLog.w("Feed", "AVAudioSession 激活告警: \(error.localizedDescription)")
        }
        #endif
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
            VideoKitLog.d("Feed", "短视频播放完毕，循环重播")
            self.player.seek(to: .zero)
            self.player.play()
        }
        
        // 监听周期时间进度
        let interval = CMTime(seconds: 0.1, preferredTimescale: CMTimeScale(NSEC_PER_SEC))
        timeObserverToken = player.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] time in
            guard let self = self else { return }
            let sec = time.seconds.isFinite ? time.seconds : 0.0
            self.currentPositionSec = sec
            
            // 只要开始推进播放进度，强制认为首帧已渲染完成
            if sec > 0.05 && !self.hasRenderedFirstFrame {
                self.hasRenderedFirstFrame = true
                self.isBuffering = false
                VideoKitLog.i("Feed", "首帧进度已推进 (\(String(format: "%.2f", sec))s)，隐去 Loading 遮罩")
            }
            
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
            VideoKitLog.d("Feed", "相同视频无需重复加载，直接 resume: \(urlString)")
            resume()
            return
        }
        
        VideoKitLog.i("Feed", "🎬 准备起播新视频: \(urlString)")
        currentURLString = urlString
        hasRenderedFirstFrame = false
        isBuffering = true
        errorMessage = nil
        cancellables.removeAll()
        
        let playURL = VideoCacheManager.shared.playableURL(for: urlString)
        let asset = AVURLAsset(url: playURL)
        let item = AVPlayerItem(asset: asset)
        
        // 1. 监听缓冲空 / 卡顿
        item.publisher(for: \.isPlaybackBufferEmpty)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] isEmpty in
                guard let self = self else { return }
                self.isBuffering = isEmpty
                if isEmpty {
                    VideoKitLog.d("Feed", "二次缓冲中 (Buffer Empty)")
                }
            }
            .store(in: &cancellables)
        
        // 2. 监听缓冲充足
        item.publisher(for: \.isPlaybackLikelyToKeepUp)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] isLikely in
                guard let self = self else { return }
                if isLikely {
                    self.isBuffering = false
                    VideoKitLog.d("Feed", "缓冲充足，恢复流畅播放")
                }
            }
            .store(in: &cancellables)
        
        // 3. 监听 Item 状态
        item.publisher(for: \.status)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] status in
                guard let self = self else { return }
                VideoKitLog.i("Feed", "AVPlayerItem 状态更新: \(status.rawValue)")
                switch status {
                case .readyToPlay:
                    VideoKitLog.i("Feed", "✅ 视频已就绪 (readyToPlay)，开始渲染并播放")
                    self.hasRenderedFirstFrame = true
                    self.isBuffering = false
                    self.errorMessage = nil
                    self.player.play()
                    self.isPlaying = true
                    
                case .failed:
                    let err = item.error ?? self.player.error
                    VideoKitLog.e("Feed", "❌ 播放失败 (status == .failed)", error: err)
                    self.errorMessage = err?.localizedDescription ?? "播放失败，请检查网络"
                    self.hasRenderedFirstFrame = true
                    self.isBuffering = false
                    self.isPlaying = false
                    
                case .unknown:
                    VideoKitLog.d("Feed", "正在探测视频流 (status == .unknown)...")
                @unknown default:
                    break
                }
            }
            .store(in: &cancellables)
        
        // 4. 监听 Player 播放速率与状态
        player.publisher(for: \.timeControlStatus)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] status in
                guard let self = self else { return }
                switch status {
                case .playing:
                    self.isPlaying = true
                    self.isBuffering = false
                    self.hasRenderedFirstFrame = true
                    VideoKitLog.d("Feed", "timeControlStatus == .playing")
                case .paused:
                    self.isPlaying = false
                    VideoKitLog.d("Feed", "timeControlStatus == .paused")
                case .waitingToPlayAtSpecifiedRate:
                    VideoKitLog.d("Feed", "timeControlStatus == .waitingToPlay (正在缓冲中...)")
                @unknown default:
                    break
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
        VideoKitLog.d("Feed", "暂停播放")
        player.pause()
        isPlaying = false
    }
    
    public func resume() {
        VideoKitLog.d("Feed", "恢复播放")
        player.play()
        isPlaying = true
    }
    
    public func seek(to seconds: Double) {
        VideoKitLog.d("Feed", "Seek 到 \(seconds)s")
        let time = CMTime(seconds: seconds, preferredTimescale: 600)
        player.seek(to: time, toleranceBefore: .zero, toleranceAfter: .zero)
    }
    
    deinit {
        if let token = timeObserverToken {
            player.removeTimeObserver(token)
        }
    }
}

import Foundation
import AVFoundation
import Combine

/// 沉浸长视频点播播放器控制器 (VodPlayer)
public final class VodPlayer: ObservableObject {
    @Published public private(set) var isPlaying: Bool = false
    @Published public private(set) var isBuffering: Bool = false
    @Published public private(set) var isEnded: Bool = false
    @Published public private(set) var currentPositionSec: Double = 0.0
    @Published public private(set) var bufferedPositionSec: Double = 0.0
    @Published public private(set) var durationSec: Double = 0.0
    @Published public private(set) var isFastForwarding: Bool = false
    @Published public var currentQuality: VideoQuality = .auto
    @Published public var resumeTip: String? = nil
    
    public private(set) var player: AVPlayer
    private var normalRate: Float = 1.0
    private var timeObserverToken: Any?
    private var cancellables = Set<AnyCancellable>()
    private var currentURLString: String = ""
    
    public init() {
        self.player = AVPlayer()
        setupTimeObserver()
    }
    
    private func setupTimeObserver() {
        NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard let self = self,
                  let item = notification.object as? AVPlayerItem,
                  item == self.player.currentItem else { return }
            self.isEnded = true
            self.isPlaying = false
        }
        
        let interval = CMTime(seconds: 0.1, preferredTimescale: CMTimeScale(NSEC_PER_SEC))
        timeObserverToken = player.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] time in
            guard let self = self else { return }
            let sec = time.seconds.isFinite ? time.seconds : 0.0
            self.currentPositionSec = sec
            
            // 实时断点记忆保存
            if !self.currentURLString.isEmpty && sec > 0 {
                VodProgressStore.shared.saveProgress(for: self.currentURLString, positionSec: sec)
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
    
    /// 加载并起播视频
    public func load(urlString: String, autoPlay: Bool = true) {
        currentURLString = urlString
        isEnded = false
        isBuffering = true
        
        VideoKitLog.i("VOD", "🎬 加载点播视频: \(urlString)")
        let playURL = VideoCacheManager.shared.playableURL(for: urlString)
        let asset = AVURLAsset(url: playURL)
        let item = AVPlayerItem(asset: asset)
        
        // 画质约束
        if let limit = currentQuality.bitrateLimit {
            item.preferredPeakBitRate = limit
            VideoKitLog.d("VOD", "设定画质码率上限: \(limit) bps")
        }
        
        // 监听状态
        item.publisher(for: \.status)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] status in
                guard let self = self else { return }
                VideoKitLog.i("VOD", "AVPlayerItem 状态更新: \(status.rawValue)")
                switch status {
                case .readyToPlay:
                    VideoKitLog.i("VOD", "✅ 点播视频就绪 (readyToPlay)")
                    self.isBuffering = false
                    
                    // 断点续播检测
                    let savedProgress = VodProgressStore.shared.getProgress(for: urlString)
                    if savedProgress > 5.0 && savedProgress < (item.duration.seconds - 5.0) {
                        self.seek(to: savedProgress)
                        let m = Int(savedProgress) / 60
                        let s = Int(savedProgress) % 60
                        self.resumeTip = String(format: "已为你自动续播至 %02d:%02d", m, s)
                        VideoKitLog.i("VOD", "触发断点续播至: \(m):\(s)")
                        DispatchQueue.main.asyncAfter(deadline: .now() + 4.0) {
                            self.resumeTip = nil
                        }
                    }
                case .failed:
                    let err = item.error ?? self.player.error
                    VideoKitLog.e("VOD", "❌ 点播视频加载失败", error: err)
                    self.isBuffering = false
                case .unknown:
                    VideoKitLog.d("VOD", "正在探测点播流媒体...")
                @unknown default:
                    break
                }
            }
            .store(in: &cancellables)
        
        player.replaceCurrentItem(with: item)
        if autoPlay {
            play()
        }
    }
    
    public func play() {
        if isEnded {
            seek(to: 0)
            isEnded = false
        }
        player.play()
        isPlaying = true
    }
    
    public func pause() {
        player.pause()
        isPlaying = false
    }
    
    public func togglePlayPause() {
        if isPlaying {
            pause()
        } else {
            play()
        }
    }
    
    public func seek(to seconds: Double) {
        let time = CMTime(seconds: seconds, preferredTimescale: 600)
        player.seek(to: time, toleranceBefore: .zero, toleranceAfter: .zero)
        if isEnded && seconds < durationSec {
            isEnded = false
        }
    }
    
    /// ⚡ 长按 2.0x 极速快进
    public func startFastForward() {
        guard isPlaying else { return }
        normalRate = player.rate > 0 ? player.rate : 1.0
        player.rate = 2.0
        isFastForwarding = true
    }
    
    /// 松开恢复原速
    public func stopFastForward() {
        guard isFastForwarding else { return }
        player.rate = normalRate
        isFastForwarding = false
    }
    
    /// 切换清晰度
    public func setQuality(_ quality: VideoQuality) {
        currentQuality = quality
        if let limit = quality.bitrateLimit {
            player.currentItem?.preferredPeakBitRate = limit
        } else {
            player.currentItem?.preferredPeakBitRate = 0
        }
    }
    
    deinit {
        if let token = timeObserverToken {
            player.removeTimeObserver(token)
        }
    }
}

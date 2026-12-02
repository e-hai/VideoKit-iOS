import Foundation
import AVFoundation
import Combine

/// 单个短视频专属独立播放器控制器 (FeedItemPlayer)
/// 每个短视频卡片拥有独立的播放内核与播放进度，彻底隔离各页面播放进度
public final class FeedItemPlayer: ObservableObject, Identifiable {
    public let id: Int
    public let videoUrl: String
    
    @Published public private(set) var isPlaying: Bool = false
    @Published public private(set) var isBuffering: Bool = false
    @Published public private(set) var currentPositionSec: Double = 0.0
    @Published public private(set) var bufferedPositionSec: Double = 0.0
    @Published public private(set) var durationSec: Double = 0.0
    @Published public private(set) var hasRenderedFirstFrame: Bool = false
    @Published public private(set) var errorMessage: String? = nil
    @Published public private(set) var playbackRate: Float = 1.0
    
    public let player: AVPlayer
    private var timeObserverToken: Any?
    private var cancellables = Set<AnyCancellable>()
    private var isPrepared: Bool = false
    
    public init(id: Int, videoUrl: String) {
        self.id = id
        self.videoUrl = videoUrl
        self.player = AVPlayer()
        self.player.actionAtItemEnd = .none
        
        setupObservers()
    }
    
    private func setupObservers() {
        // 循环播放
        NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard let self = self,
                  let item = notification.object as? AVPlayerItem,
                  item == self.player.currentItem else { return }
            VideoKitLog.d("FeedPlayer[\(self.id)]", "视频播放结束，循环起播")
            self.player.seek(to: .zero)
            self.player.play()
            self.player.rate = self.playbackRate
        }
        
        // 进度监控
        let interval = CMTime(seconds: 0.1, preferredTimescale: CMTimeScale(NSEC_PER_SEC))
        timeObserverToken = player.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] time in
            guard let self = self else { return }
            let sec = time.seconds.isFinite ? time.seconds : 0.0
            self.currentPositionSec = sec
            
            if sec > 0.05 && !self.hasRenderedFirstFrame {
                self.hasRenderedFirstFrame = true
                self.isBuffering = false
                VideoKitLog.i("FeedPlayer[\(self.id)]", "首帧进度推进 (\(String(format: "%.2f", sec))s)，隐去 Loading 圈")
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
    
    public func prepare() {
        guard !isPrepared else { return }
        isPrepared = true
        
        VideoKitLog.i("FeedPlayer[\(id)]", "🎬 准备加载专属媒体源: \(videoUrl)")
        let playURL = VideoCacheManager.shared.playableURL(for: videoUrl)
        let asset = AVURLAsset(url: playURL)
        let item = AVPlayerItem(asset: asset)
        
        // 监听状态
        item.publisher(for: \.status)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] status in
                guard let self = self else { return }
                VideoKitLog.i("FeedPlayer[\(self.id)]", "AVPlayerItem status: \(status.rawValue)")
                switch status {
                case .readyToPlay:
                    self.hasRenderedFirstFrame = true
                    self.isBuffering = false
                    self.errorMessage = nil
                    if self.isPlaying {
                        self.player.play()
                        self.player.rate = self.playbackRate
                    }
                case .failed:
                    let err = item.error ?? self.player.error
                    VideoKitLog.e("FeedPlayer[\(self.id)]", "❌ 播放异常", error: err)
                    self.errorMessage = err?.localizedDescription ?? "播放失败"
                    self.hasRenderedFirstFrame = true
                    self.isBuffering = false
                    self.isPlaying = false
                case .unknown:
                    break
                @unknown default:
                    break
                }
            }
            .store(in: &cancellables)
        
        // 监听缓冲
        item.publisher(for: \.isPlaybackBufferEmpty)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] isEmpty in
                self?.isBuffering = isEmpty
            }
            .store(in: &cancellables)
        
        item.publisher(for: \.isPlaybackLikelyToKeepUp)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] isLikely in
                if isLikely { self?.isBuffering = false }
            }
            .store(in: &cancellables)
        
        player.replaceCurrentItem(with: item)
    }
    
    public func play() {
        prepare()
        VideoKitLog.i("FeedPlayer[\(id)]", "▶️ 启动播放")
        player.play()
        player.rate = playbackRate
        isPlaying = true
    }

    /// 设置单页播放倍速，自动将输入 clamp 至 `0.5...3.0`。
    /// 宿主可直接调用此 API 替代直接操作底层 `AVPlayer.rate`。
    /// - 非有限值（`NaN` / `Infinity`）将被忽略并记录告警日志；
    /// - 仅在当前处于播放态 (`isPlaying == true`) 时即时同步 `player.rate`，暂停态不会意外起播。
    public func setPlaybackRate(_ rate: Float) {
        guard rate.isFinite else {
            VideoKitLog.w("FeedPlayer[\(id)]", "忽略非法播放倍速: \(rate)")
            return
        }
        let clamped = min(max(rate, 0.5), 3.0)
        playbackRate = clamped
        if isPlaying {
            player.rate = clamped
        }
    }
    
    public func pause() {
        VideoKitLog.d("FeedPlayer[\(id)]", "⏸ 暂停播放")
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
        VideoKitLog.d("FeedPlayer[\(id)]", "Seek 到 \(seconds)s")
        let time = CMTime(seconds: seconds, preferredTimescale: 600)
        player.seek(to: time, toleranceBefore: .zero, toleranceAfter: .zero)
    }
    
    deinit {
        if let token = timeObserverToken {
            player.removeTimeObserver(token)
        }
        player.replaceCurrentItem(with: nil)
    }
}

/// 集中式多播放器调度池 (FeedPlayerPool)
/// 负责管理短视频流中多个独立播放器的生命周期调度，保障当前只有 1 个页面发声播放
public final class FeedPlayerPool: ObservableObject {
    public static let shared = FeedPlayerPool()
    
    @Published public private(set) var activeIndex: Int = 0
    private var players: [Int: FeedItemPlayer] = [:]
    private var poolRate: Float = 1.0
    // 使用可重入递归锁 NSRecursiveLock，彻底杜绝同线程嵌套调用发生的死锁 (DEADLOCK)
    private let lock = NSRecursiveLock()
    
    private init() {
        setupGlobalAudioSession()
    }
    
    private func setupGlobalAudioSession() {
        #if os(iOS)
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                try AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
                try AVAudioSession.sharedInstance().setActive(true)
                VideoKitLog.i("FeedPool", "全局 AVAudioSession 初始化就绪")
            } catch {
                VideoKitLog.w("FeedPool", "全局 AVAudioSession 激活告警: \(error.localizedDescription)")
            }
        }
        #endif
    }
    
    /// 获取或创建指定 Page 索引的独立播放器 (线程安全，支持递归访问)
    public func player(for index: Int, videoUrl: String) -> FeedItemPlayer {
        lock.lock()
        defer { lock.unlock() }
        
        if let existing = players[index] {
            return existing
        }
        let newPlayer = FeedItemPlayer(id: index, videoUrl: videoUrl)
        newPlayer.setPlaybackRate(poolRate)
        players[index] = newPlayer
        return newPlayer
    }

    /// 统一设置池内所有短视频卡片的播放倍速（clamp 至 `0.5...3.0`），后续新建卡片自动继承该倍速。
    /// 宿主可直接调用此 API 替代遍历或直接修改底层 `AVPlayer.rate`。
    public func setPlaybackRateForAll(_ rate: Float) {
        guard rate.isFinite else {
            VideoKitLog.w("FeedPool", "忽略非法全局播放倍速: \(rate)")
            return
        }
        let clamped = min(max(rate, 0.5), 3.0)
        lock.lock()
        poolRate = clamped
        let currentPlayers = Array(players.values)
        lock.unlock()

        for itemPlayer in currentPlayers {
            itemPlayer.setPlaybackRate(clamped)
        }
    }
    
    /// 激活指定页面起播，并自动暂停其他所有页面 (无死锁安全保障)
    public func activate(index: Int, videoUrl: String) {
        lock.lock()
        activeIndex = index
        let targetPlayer = player(for: index, videoUrl: videoUrl)
        
        // 暂停非当前激活页面
        for (idx, p) in players where idx != index {
            p.pause()
        }
        lock.unlock()
        
        targetPlayer.play()
        VideoKitLog.i("FeedPool", "🔥 成功激活 Page [\(index)] 起播，其余所有页面已暂停")
    }
    
    /// 暂停全部播放器
    public func pauseAll() {
        lock.lock()
        defer { lock.unlock() }
        for (_, p) in players {
            p.pause()
        }
        VideoKitLog.d("FeedPool", "所有播放器已暂停")
    }
}

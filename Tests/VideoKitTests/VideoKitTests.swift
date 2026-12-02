import XCTest
@testable import VideoKit

final class VideoKitTests: XCTestCase {
    
    func testVersion() {
        XCTAssertEqual(VideoKit.version, "1.0.3")
    }
    
    func testCacheManager() {
        let manager = VideoCacheManager.shared
        let url = "https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4"
        let fileUrl = manager.cacheFileURL(for: url)
        XCTAssertFalse(fileUrl.path.isEmpty)
        XCTAssertTrue(fileUrl.path.contains("VideoKitMediaCache"))
    }
    
    func testClipEngineParams() {
        let params = ClipParams(
            trimStartSec: 10.0,
            trimEndSec: 35.0,
            filterName: "Vivid",
            brightness: 0.6,
            contrast: 0.7,
            saturation: 0.8
        )
        let engine = ClipEngine(params: params)
        XCTAssertEqual(engine.getTrimDuration(), 25.0)
        XCTAssertEqual(engine.currentParams.filterName, "Vivid")
    }
    
    func testVodProgressStore() {
        let store = VodProgressStore.shared
        let testUrl = "https://example.com/test_video.mp4"
        store.clearProgress(for: testUrl)
        store.saveProgress(for: testUrl, positionSec: 42.5)
        XCTAssertEqual(store.getProgress(for: testUrl), 42.5)
        store.clearProgress(for: testUrl)
        XCTAssertEqual(store.getProgress(for: testUrl), 0.0)
    }

    func testVodProgressStorePreservesProgressWhenPositionBelowThreshold() {
        let store = VodProgressStore.shared
        let testUrl = "https://example.com/test_loop_video.mp4"
        store.clearProgress(for: testUrl)

        store.saveProgress(for: testUrl, positionSec: 5.0)
        XCTAssertEqual(store.getProgress(for: testUrl), 5.0)

        // Simulates a looping video wrapping back to 1.0s / 0.0s: must not clear existing progress.
        store.saveProgress(for: testUrl, positionSec: 1.0)
        XCTAssertEqual(store.getProgress(for: testUrl), 5.0)

        store.saveProgress(for: testUrl, positionSec: 0.0)
        XCTAssertEqual(store.getProgress(for: testUrl), 5.0)

        // Clearing is only allowed through explicit clearProgress(for:).
        store.clearProgress(for: testUrl)
        XCTAssertEqual(store.getProgress(for: testUrl), 0.0)
    }

    func testVodProgressStoreCustomMinValidPositionSec() {
        let store = VodProgressStore.shared
        let testUrl = "https://example.com/test_custom_threshold.mp4"
        store.clearProgress(for: testUrl)

        store.saveProgress(for: testUrl, positionSec: 2.0, minValidPositionSec: 1.0)
        XCTAssertEqual(store.getProgress(for: testUrl), 2.0)

        store.saveProgress(for: testUrl, positionSec: 0.5, minValidPositionSec: 1.0)
        XCTAssertEqual(store.getProgress(for: testUrl), 2.0)

        store.clearProgress(for: testUrl)
        XCTAssertEqual(store.getProgress(for: testUrl), 0.0)
    }
    
    func testQualityBitrates() {
        XCTAssertNil(VideoQuality.auto.bitrateLimit)
        XCTAssertEqual(VideoQuality.fhd1080.bitrateLimit, 8_000_000)
        XCTAssertEqual(VideoQuality.hd720.bitrateLimit, 3_500_000)
        XCTAssertEqual(VideoQuality.sd480.bitrateLimit, 1_200_000)
    }

    func testFeedItemPlayerPlaybackRate() {
        let itemPlayer = FeedItemPlayer(id: 8001, videoUrl: "https://example.com/feed_rate.mp4")
        XCTAssertEqual(itemPlayer.playbackRate, 1.0)
        XCTAssertFalse(itemPlayer.isPlaying)

        // Setting rate while paused stores playbackRate without auto-starting playback.
        itemPlayer.setPlaybackRate(2.0)
        XCTAssertEqual(itemPlayer.playbackRate, 2.0)
        XCTAssertFalse(itemPlayer.isPlaying)
        XCTAssertEqual(itemPlayer.player.rate, 0.0)

        // play() must preserve the configured playbackRate instead of resetting player.rate to 1.0.
        itemPlayer.play()
        XCTAssertTrue(itemPlayer.isPlaying)
        XCTAssertEqual(itemPlayer.playbackRate, 2.0)
        XCTAssertEqual(itemPlayer.player.rate, 2.0)

        // Updating rate during active playback applies immediately to player.rate.
        itemPlayer.setPlaybackRate(1.5)
        XCTAssertEqual(itemPlayer.playbackRate, 1.5)
        XCTAssertEqual(itemPlayer.player.rate, 1.5)

        // Clamp bounds and ignore non-finite values.
        itemPlayer.setPlaybackRate(0.1)
        XCTAssertEqual(itemPlayer.playbackRate, 0.5)
        XCTAssertEqual(itemPlayer.player.rate, 0.5)

        itemPlayer.setPlaybackRate(4.0)
        XCTAssertEqual(itemPlayer.playbackRate, 3.0)
        XCTAssertEqual(itemPlayer.player.rate, 3.0)

        itemPlayer.setPlaybackRate(.nan)
        XCTAssertEqual(itemPlayer.playbackRate, 3.0)
        itemPlayer.setPlaybackRate(.infinity)
        XCTAssertEqual(itemPlayer.playbackRate, 3.0)

        itemPlayer.pause()
    }

    func testFeedPlayerPoolPlaybackRateInheritance() {
        let pool = FeedPlayerPool.shared
        defer {
            pool.setPlaybackRateForAll(1.0)
            pool.pauseAll()
        }

        let existing = pool.player(for: 9101, videoUrl: "https://example.com/pool_9101.mp4")
        XCTAssertEqual(existing.playbackRate, 1.0)

        pool.setPlaybackRateForAll(2.0)
        XCTAssertEqual(existing.playbackRate, 2.0)

        // Newly created player in the pool must inherit poolRate automatically.
        let newlyCreated = pool.player(for: 9102, videoUrl: "https://example.com/pool_9102.mp4")
        XCTAssertEqual(newlyCreated.playbackRate, 2.0)

        // Clamp bounds and non-finite ignore at pool level.
        pool.setPlaybackRateForAll(0.1)
        XCTAssertEqual(existing.playbackRate, 0.5)
        XCTAssertEqual(newlyCreated.playbackRate, 0.5)

        pool.setPlaybackRateForAll(4.0)
        XCTAssertEqual(existing.playbackRate, 3.0)
        XCTAssertEqual(newlyCreated.playbackRate, 3.0)

        pool.setPlaybackRateForAll(.nan)
        XCTAssertEqual(existing.playbackRate, 3.0)
        XCTAssertEqual(newlyCreated.playbackRate, 3.0)
    }
}

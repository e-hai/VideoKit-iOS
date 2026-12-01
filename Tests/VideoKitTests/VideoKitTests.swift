import XCTest
@testable import VideoKit

final class VideoKitTests: XCTestCase {
    
    func testVersion() {
        XCTAssertEqual(VideoKit.version, "1.0.2")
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
}

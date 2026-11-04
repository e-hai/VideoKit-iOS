import Foundation

public struct MediaItem: Identifiable, Sendable {
    public let id: String
    public let title: String
    public let author: String
    public let url: String
    public let codec: String
    
    public init(id: String, title: String, author: String, url: String, codec: String) {
        self.id = id
        self.title = title
        self.author = author
        self.url = url
        self.codec = codec
    }
}

public struct SampleMediaCatalog {
    /// 竖滑短视频数据源
    public static let feedSources: [MediaItem] = [
        MediaItem(
            id: "feed_1",
            title: "Big Buck Bunny - 4K 原生画质 60fps 秒开测试",
            author: "@Blender Foundation",
            url: "https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4",
            codec: "H.264 / AAC"
        ),
        MediaItem(
            id: "feed_2",
            title: "Elephants Dream - 双向预加载秒播极速切页",
            author: "@Orange Open Movie",
            url: "https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ElephantsDream.mp4",
            codec: "H.264 / AAC"
        ),
        MediaItem(
            id: "feed_3",
            title: "For Bigger Blazes - 4K 极限运动瞬间捕捉",
            author: "@Google Media",
            url: "https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerBlazes.mp4",
            codec: "H.264 / AAC"
        ),
        MediaItem(
            id: "feed_4",
            title: "We Are Going On Bullrun - 极速赛道风驰电掣",
            author: "@Bullrun Special",
            url: "https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/WeAreGoingOnBullrun.mp4",
            codec: "H.264 / AAC"
        )
    ]
    
    /// 长视频点播源
    public static let vodPreview = MediaItem(
        id: "vod_1",
        title: "Tears of Steel - 工业级长视频沉浸式点播 (多画质/手势/弹幕/CC)",
        author: "@Mango Open Movie",
        url: "https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/TearsOfSteel.mp4",
        codec: "H.264 / 1080P"
    )
    
    /// 剪辑预览源
    public static let clipPreview = MediaItem(
        id: "clip_1",
        title: "Sintel Trailer - 剪辑调参时间轴与滤镜调色",
        author: "@Blender Studio",
        url: "https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/Sintel.mp4",
        codec: "H.264 / 720P"
    )
}

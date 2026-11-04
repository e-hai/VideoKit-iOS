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
    /// 竖滑短视频高可用数据源 (全面对齐 Android 端，经真实 HTTP 200/206 探测)
    public static let feedSources: [MediaItem] = [
        MediaItem(
            id: "feed_oceans",
            title: "Oceans & Marine Wildlife - 4K 极清海洋生物",
            author: "@VideoJS",
            url: "https://vjs.zencdn.net/v/oceans.mp4",
            codec: "H.264 / AAC"
        ),
        MediaItem(
            id: "feed_sintel",
            title: "Sintel Open Movie Trailer - 经典动画电影预告",
            author: "@W3C",
            url: "https://media.w3.org/2010/05/sintel/trailer.mp4",
            codec: "H.264 / AAC"
        ),
        MediaItem(
            id: "feed_flower",
            title: "Blossom Flower Nature Shot - 自然延时微距摄影",
            author: "@MDN",
            url: "https://interactive-examples.mdn.mozilla.net/media/cc0-videos/flower.mp4",
            codec: "H.264 / AAC"
        ),
        MediaItem(
            id: "feed_bbb",
            title: "Big Buck Bunny - 10s 秒播极速基线短片",
            author: "@test-videos",
            url: "https://test-videos.co.uk/vids/bigbuckbunny/mp4/h264/360/Big_Buck_Bunny_360_10s_1MB.mp4",
            codec: "H.264 / AAC"
        )
    ]
    
    /// 长视频点播源 (Apple 官方多码率 HLS 自适应流)
    public static let vodPreview = MediaItem(
        id: "apple_hls_multibitrate",
        title: "Apple HLS 多画质自适应流 (360P/720P/1080P/4K)",
        author: "@Apple Developer",
        url: "https://devstreaming-cdn.apple.com/videos/streaming/examples/img_bipbop_adv_example_fmp4/master.m3u8",
        codec: "HLS / fMP4"
    )
    
    /// 剪辑预览默认片源
    public static let clipPreview = MediaItem(
        id: "clip_sintel",
        title: "Sintel Trailer - 剪辑调参时间轴与滤镜调色",
        author: "@Blender Studio",
        url: "https://media.w3.org/2010/05/sintel/trailer.mp4",
        codec: "H.264 / 720P"
    )
}

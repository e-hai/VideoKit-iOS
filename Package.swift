// swift-tools-version: 5.9
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "VideoKit",
    defaultLocalization: "zh-Hans",
    platforms: [
        .iOS(.v15)
    ],
    products: [
        .library(
            name: "VideoKit",
            targets: ["VideoKit"]
        )
    ],
    dependencies: [],
    targets: [
        .target(
            name: "VideoKit",
            dependencies: [],
            path: "Sources/VideoKit"
        ),
        .testTarget(
            name: "VideoKitTests",
            dependencies: ["VideoKit"],
            path: "Tests/VideoKitTests"
        )
    ],
    swiftLanguageVersions: [.v5]
)

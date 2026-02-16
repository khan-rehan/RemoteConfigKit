// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "RemoteConfigKit",
    platforms: [
        .iOS(.v16),
        .macOS(.v13)
    ],
    products: [
        .library(
            name: "RemoteConfigKit",
            targets: ["RemoteConfigKit"]
        )
    ],
    targets: [
        .target(
            name: "RemoteConfigKit",
            path: "Sources/RemoteConfigKit"
        ),
        .testTarget(
            name: "RemoteConfigKitTests",
            dependencies: ["RemoteConfigKit"],
            path: "Tests/RemoteConfigKitTests"
        )
    ]
)

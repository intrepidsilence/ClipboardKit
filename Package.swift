// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "ClipboardKit",
    platforms: [
        .macOS(.v14),
        .iOS(.v17),
        .watchOS(.v10),
        .tvOS(.v17),
        .visionOS(.v1)
    ],
    products: [
        .library(
            name: "ClipboardKit",
            targets: ["ClipboardKit"]
        ),
    ],
    targets: [
        .target(
            name: "ClipboardKit",
            swiftSettings: [
                .enableExperimentalFeature("StrictConcurrency"),
            ]
        ),
        .testTarget(
            name: "ClipboardKitTests",
            dependencies: ["ClipboardKit"]
        ),
    ]
)

// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Lumina",
    platforms: [
        .iOS(.v17),
        .visionOS(.v2),
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "LuminaKit",
            targets: ["LuminaKit"]
        )
    ],
    targets: [
        .target(
            name: "LuminaKit",
            path: "Sources/LuminaKit",
            swiftSettings: [
                .swiftLanguageMode(.v6)
            ]
        ),
        .testTarget(
            name: "LuminaKitTests",
            dependencies: ["LuminaKit"],
            path: "Tests/LuminaKitTests",
            swiftSettings: [
                .swiftLanguageMode(.v6)
            ]
        )
    ]
)

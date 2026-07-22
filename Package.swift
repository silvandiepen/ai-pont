// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "ai-pont",
    platforms: [
        .macOS(.v13),
        .iOS(.v16),
        .tvOS(.v16),
        .watchOS(.v9),
        .visionOS(.v1)
    ],
    products: [
        .library(name: "AIPontCore", targets: ["AIPontCore"]),
        .library(name: "AIPontOpenAI", targets: ["AIPontOpenAI"]),
        .library(name: "AIPontAnthropic", targets: ["AIPontAnthropic"]),
        .library(name: "AIPontCompat", targets: ["AIPontCompat"])
    ],
    targets: [
        .target(name: "AIPontCore", path: "libs/swift/Sources/AIPontCore"),
        .target(name: "AIPontOpenAI", dependencies: ["AIPontCore"], path: "libs/swift/Sources/AIPontOpenAI"),
        .target(name: "AIPontAnthropic", dependencies: ["AIPontCore"], path: "libs/swift/Sources/AIPontAnthropic"),
        .target(name: "AIPontCompat", dependencies: ["AIPontCore"], path: "libs/swift/Sources/AIPontCompat"),
        .testTarget(
            name: "AIPontTests",
            dependencies: ["AIPontCore", "AIPontOpenAI", "AIPontAnthropic", "AIPontCompat"],
            path: "libs/swift/Tests/AIPontTests"
        )
    ]
)

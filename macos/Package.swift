// swift-tools-version: 5.10

import PackageDescription

let package = Package(
    name: "BitTonic",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .library(name: "BitTonicCore", targets: ["BitTonicCore"]),
        .library(name: "BitTonicPlatformMac", targets: ["BitTonicPlatformMac"]),
        .executable(name: "BitTonic", targets: ["BitTonicApp"])
    ],
    targets: [
        .target(
            name: "BitTonicCore",
            dependencies: [],
            path: "Sources/BitTonicCore"
        ),
        .target(
            name: "BitTonicPlatformMac",
            dependencies: ["BitTonicCore"],
            path: "Sources/BitTonicPlatformMac"
        ),
        .executableTarget(
            name: "BitTonicApp",
            dependencies: ["BitTonicCore", "BitTonicPlatformMac"],
            path: "Sources/BitTonicApp",
            resources: [
                .copy("Resources")
            ]
        ),
        .testTarget(
            name: "BitTonicCoreTests",
            dependencies: ["BitTonicCore"],
            path: "Tests/BitTonicCoreTests"
        )
    ]
)

// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "Owly",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .library(
            name: "StorageCore",
            targets: ["StorageCore"]
        ),
        .executable(
            name: "owly",
            targets: ["StorageCLI"]
        ),
    ],
    dependencies: [
        .package(
            url: "https://github.com/apple/swift-argument-parser.git",
            from: "1.8.2"
        )
    ],
    targets: [
        .target(
            name: "StorageCore",
            resources: [
                .copy("../../Resources")
            ]
        ),
        .executableTarget(
            name: "StorageCLI",
            dependencies: [
                "StorageCore",
                .product(
                    name: "ArgumentParser",
                    package: "swift-argument-parser"
                ),
            ]
        ),
        .testTarget(
            name: "StorageCoreTests",
            dependencies: ["StorageCore"]
        ),
        .testTarget(
            name: "StorageCLITests",
            dependencies: [
                "StorageCLI",
                "StorageCore",
            ]
        ),
        .testTarget(
            name: "PerformanceTests",
            dependencies: [
                "StorageCLI",
                "StorageCore",
            ],
            path: "Tests/Performance"
        ),
    ]
)

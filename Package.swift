// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "MacOSActionButton",
    platforms: [
        .macOS(.v14),
    ],
    products: [
        .library(
            name: "ActionButtonCore",
            targets: ["ActionButtonCore"]
        ),
        .executable(
            name: "MacOSActionButton",
            targets: ["MacOSActionButton"]
        ),
    ],
    targets: [
        .target(
            name: "ActionButtonCore"
        ),
        .executableTarget(
            name: "MacOSActionButton",
            dependencies: ["ActionButtonCore"]
        ),
        .testTarget(
            name: "ActionButtonCoreTests",
            dependencies: ["ActionButtonCore"]
        ),
    ]
)

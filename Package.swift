// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "DarkRoast",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "DarkRoast"),
        .testTarget(name: "DarkRoastTests", dependencies: ["DarkRoast"]),
    ]
)

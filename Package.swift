// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "TheMaximizer",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(name: "TheMaximizer", path: "Sources")
    ]
)

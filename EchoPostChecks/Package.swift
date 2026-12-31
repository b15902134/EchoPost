// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "EchoPostChecks",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "EPModelCore"),
        .testTarget(name: "EPModelCoreTests", dependencies: ["EPModelCore"])
    ]
)

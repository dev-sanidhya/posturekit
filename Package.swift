// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "PostureKit",
    platforms: [.macOS(.v13)],
    products: [.library(name: "PostureKit", targets: ["PostureKit"])],
    targets: [
        .target(name: "PostureKit"),
        .executableTarget(name: "PostureKitChecks", dependencies: ["PostureKit"]),
    ]
)

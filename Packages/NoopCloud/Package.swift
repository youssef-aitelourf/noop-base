// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "NoopCloud",
    platforms: [.iOS(.v17), .macOS(.v13)],
    products: [.library(name: "NoopCloud", targets: ["NoopCloud"])],
    targets: [
        .target(name: "NoopCloud"),
        .testTarget(name: "NoopCloudTests", dependencies: ["NoopCloud"]),
    ]
)

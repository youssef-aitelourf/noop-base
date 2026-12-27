// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "NoopRaw",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "NoopRaw", targets: ["NoopRaw"]),
    ],
    targets: [
        .target(name: "NoopRaw"),
        .testTarget(name: "NoopRawTests", dependencies: ["NoopRaw"]),
    ]
)

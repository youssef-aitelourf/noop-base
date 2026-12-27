// swift-tools-version: 6.0
import PackageDescription

/// A4 end-to-end helper: drives the real `NoopRaw` recorder, login, upload and summary calls against
/// the local Noop 1 test server. Every byte it generates is made up.
let package = Package(
    name: "RawE2E",
    platforms: [.macOS(.v14)],
    dependencies: [
        .package(path: "../../Packages/NoopRaw"),
    ],
    targets: [
        .executableTarget(
            name: "raw-e2e",
            dependencies: [.product(name: "NoopRaw", package: "NoopRaw")]
        ),
    ]
)

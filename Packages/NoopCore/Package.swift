// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "NoopCore",
    defaultLocalization: "fr",
    platforms: [.iOS(.v17), .macOS(.v13)],
    products: [
        .library(name: "NoopCore", targets: ["NoopCore"]),
    ],
    dependencies: [
        .package(path: "../NoopCloud"),
    ],
    targets: [
        .target(
            name: "NoopCore",
            dependencies: ["NoopCloud"],
            resources: [.copy("Resources/Localizable.xcstrings")]
        ),
        .testTarget(name: "NoopCoreTests", dependencies: ["NoopCore"]),
    ]
)
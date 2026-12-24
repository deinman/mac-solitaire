// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "KlondikeEngine",
    platforms: [.macOS(.v27)],
    products: [
        .library(name: "KlondikeEngine", targets: ["KlondikeEngine"])
    ],
    targets: [
        .target(name: "KlondikeEngine"),
        .testTarget(
            name: "KlondikeEngineTests",
            dependencies: ["KlondikeEngine"],
            resources: [.copy("Saves")]
        ),
    ],
    swiftLanguageModes: [.v6]
)

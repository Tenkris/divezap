// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "DiveZap",
    platforms: [.macOS(.v26)],
    dependencies: [
        .package(url: "https://github.com/argmaxinc/argmax-oss-swift.git", exact: "1.2.0")
    ],
    targets: [
        .executableTarget(name: "DiveZap", dependencies: [
            .product(name: "WhisperKit", package: "argmax-oss-swift")
        ], path: "Sources"),
        .testTarget(name: "VoiceTests", dependencies: ["DiveZap"], path: "Tests/Voice")
    ]
)

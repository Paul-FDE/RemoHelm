// swift-tools-version: 6.2
import PackageDescription
let package = Package(
    name: "RemoHelm",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "AudioExceptionGuard", publicHeadersPath: "include"),
        .executableTarget(name: "RemoteMic", dependencies: ["AudioExceptionGuard"]),
        .testTarget(name: "RemoteMicTests", dependencies: ["RemoteMic"])
    ],
    swiftLanguageModes: [.v5]
)

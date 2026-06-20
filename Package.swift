// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "AppleContainerDesktop",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "AppleContainerDesktop", targets: ["AppleContainerDesktop"])
    ],
    targets: [
        .executableTarget(name: "AppleContainerDesktop"),
        .testTarget(name: "AppleContainerDesktopTests", dependencies: ["AppleContainerDesktop"])
    ]
)

// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "OverlayCore",
    platforms: [.iOS(.v16)],
    products: [
        .library(name: "OverlayCore", targets: ["OverlayCore"])
    ],
    targets: [
        .target(name: "OverlayCore"),
        .testTarget(name: "OverlayCoreTests", dependencies: ["OverlayCore"])
    ]
)

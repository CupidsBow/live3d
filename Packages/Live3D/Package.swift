// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Live3D",
    platforms: [
        .iOS("27.0"),
        .macOS(.v14)
    ],
    products: [
        .library(name: "Live3DCore", targets: ["Live3DCore"]),
        .library(name: "Live3DDevice", targets: ["Live3DDevice"]),
        .library(name: "Live3DEyeTracking", targets: ["Live3DEyeTracking"]),
        .library(name: "Live3DRendering", targets: ["Live3DRendering"]),
        .library(name: "Live3DUI", targets: ["Live3DUI"])
    ],
    targets: [
        .target(name: "Live3DCore"),
        .target(name: "Live3DDevice", dependencies: ["Live3DCore"]),
        .target(name: "Live3DEyeTracking", dependencies: ["Live3DCore"]),
        .target(name: "Live3DRendering", dependencies: ["Live3DCore"]),
        .target(
            name: "Live3DUI",
            dependencies: [
                "Live3DCore",
                "Live3DDevice",
                "Live3DEyeTracking",
                "Live3DRendering"
            ]
        ),
        .testTarget(name: "Live3DCoreTests", dependencies: ["Live3DCore"])
    ],
    swiftLanguageVersions: [.v5]
)

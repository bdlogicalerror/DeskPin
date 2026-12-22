// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "DeskPin",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(name: "DeskPinCore", targets: ["DeskPinCore"]),
        .executable(name: "DeskPin", targets: ["DeskPin"])
    ],
    targets: [
        .target(
            name: "DeskPinCore"
        ),
        .executableTarget(
            name: "DeskPin",
            dependencies: ["DeskPinCore"]
        ),
        .testTarget(
            name: "DeskPinCoreTests",
            dependencies: ["DeskPinCore"]
        )
    ]
)

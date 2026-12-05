// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Olivine",
    platforms: [.macOS(.v26)],
    products: [
        .executable(name: "Olivine", targets: ["OlivineApp"]),
        .library(name: "OlivineWidgets", targets: ["OlivineWidgets"]),
    ],
    targets: [
        .target(name: "OlivineCore"),
        .target(name: "OlivineUI", dependencies: ["OlivineCore"]),
        .executableTarget(name: "OlivineApp", dependencies: ["OlivineCore", "OlivineUI"]),
        // Compiled here to stay in sync; packaged as a widget extension from an Xcode project.
        .target(name: "OlivineWidgets", dependencies: ["OlivineCore", "OlivineUI"]),
        .testTarget(name: "OlivineCoreTests", dependencies: ["OlivineCore"]),
    ]
)

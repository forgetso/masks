// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "masks",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [
        .library(name: "Masks", targets: ["Masks"]),
    ],
    targets: [
        .target(name: "Masks", path: "swift/Sources/Masks"),
        .testTarget(name: "MasksTests", dependencies: ["Masks"], path: "swift/Tests/MasksTests"),
    ]
)

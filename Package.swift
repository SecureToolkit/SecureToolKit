// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "SecureToolKit",
    platforms: [
        .macOS(.v13),
        .iOS(.v16),
        .tvOS(.v16),
        .watchOS(.v9),
        .visionOS(.v1),
    ],
    products: [
        .library(
            name: "SecureToolKitCore",
            targets: ["SecureToolKitCore"]
        ),
    ],
    dependencies: [],
    targets: [
        .target(name: "SecureToolKitCore"),
        .testTarget(
            name: "SecureToolKitTesting",
            dependencies: ["SecureToolKitCore"]
        ),
    ],
    swiftLanguageModes: [.v6]
)

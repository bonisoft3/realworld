// swift-tools-version: 6.0
import PackageDescription

// Matches Packages/omnishell: DivKit is iOS-only, so the RealWorldApp UI executable target is built for iOS DivKit builds while macOS runs RealWorldTests.
let enableIosDivKit = Context.environment["OMNISHELL_IOS_DIVKIT"] == "1"

let package = Package(
    name: "RealWorld",
    platforms: [
        .macOS(.v14),
        .iOS(.v16)
    ],
    products: [
        .library(
            name: "RealWorld",
            targets: ["RealWorld"]
        ),
    ] + (enableIosDivKit ? [
        .executable(
            name: "RealWorldApp",
            targets: ["RealWorldApp"]
        ),
    ] : []),
    dependencies: [
        .package(path: "Packages/omnishell")
    ],
    targets: [
        .target(
            name: "RealWorld",
            dependencies: [
                .product(name: "Omnishell", package: "omnishell")
            ],
            path: "Sources/RealWorld",
            resources: [
                .process("Resources")
            ]
        ),
        .testTarget(
            name: "RealWorldTests",
            dependencies: ["RealWorld"],
            path: "Tests/RealWorldTests"
        ),
    ] + (enableIosDivKit ? [
        .executableTarget(
            name: "RealWorldApp",
            dependencies: ["RealWorld"],
            path: "Sources/RealWorldApp"
        ),
    ] : [])
)

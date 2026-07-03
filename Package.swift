// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "DrishtiCaptureSDK",
    platforms: [.iOS(.v13)],
    products: [
        .library(name: "DrishtiCaptureSDK", targets: ["DrishtiCaptureSDK"])
    ],
    targets: [
        .target(
            name: "DrishtiCaptureSDK",
            dependencies: [],
            path: "Sources/DrishtiCaptureSDK"
        ),
        .testTarget(
            name: "DrishtiCaptureSDKTests",
            dependencies: ["DrishtiCaptureSDK"],
            path: "Tests/DrishtiCaptureSDKTests"
        )
    ]
)

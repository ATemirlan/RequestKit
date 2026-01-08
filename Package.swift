// swift-tools-version: 6.0
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "RequestKit",
    platforms: [.iOS(.v16)],
    products: [
        .library(
            name: "RequestKit",
            targets: ["RequestKit"]
        ),
    ],
    targets: [
        .target(
            name: "RequestKit"
        ),
        .testTarget(
            name: "RequestKitTests",
            dependencies: ["RequestKit"]
        )
    ]
)

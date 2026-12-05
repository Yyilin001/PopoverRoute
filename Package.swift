// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "PopoverRoute",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "PopoverRoute", targets: ["PopoverRoute"])],
    targets: [
        .target(name: "PopoverRoute"),
        .testTarget(name: "PopoverRouteTests", dependencies: ["PopoverRoute"]),
    ]
)

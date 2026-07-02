// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "MultiBrowserHub",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(name: "MultiBrowserHubCore", targets: ["MultiBrowserHubCore"]),
        .executable(name: "MultiBrowserHub", targets: ["MultiBrowserHub"]),
        .executable(name: "MultiBrowserHubCoreChecks", targets: ["MultiBrowserHubCoreChecks"])
    ],
    targets: [
        .target(name: "MultiBrowserHubCore"),
        .executableTarget(
            name: "MultiBrowserHub",
            dependencies: ["MultiBrowserHubCore"]
        ),
        .executableTarget(
            name: "MultiBrowserHubCoreChecks",
            dependencies: ["MultiBrowserHubCore"]
        )
    ]
)

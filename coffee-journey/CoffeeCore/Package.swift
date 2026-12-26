// swift-tools-version: 6.2

import PackageDescription


// The same as in the build settings of the app, because a package does not inherit them.
let swiftSettings: [SwiftSetting] = [
    .defaultIsolation(MainActor.self),
    .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
    .enableUpcomingFeature("InferIsolatedConformances"),
    .enableUpcomingFeature("MemberImportVisibility"),
]

let package = Package(
    name: "CoffeeCore",
    // macOS is only supported so that the tests can run without a simulator.
    platforms: [.iOS("27.3"), .macOS("27.0")],
    products: [
        .library(name: "CoffeeCore", targets: ["CoffeeCore"]),
    ],
    targets: [
        .target(name: "CoffeeCore", swiftSettings: swiftSettings),
        .testTarget(name: "CoffeeCoreTests", dependencies: ["CoffeeCore"], swiftSettings: swiftSettings),
    ]
)

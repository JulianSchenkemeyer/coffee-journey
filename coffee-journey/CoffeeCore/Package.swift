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
    // Raise it together with iOS, so that `swift test` can use the same new APIs as the app.
    platforms: [.iOS("27.3"), .macOS("27.3")],
    products: [
        .library(name: "CoffeeCore", targets: ["CoffeeCore"]),
        .library(name: "CoffeeSampleData", targets: ["CoffeeSampleData"]),
    ],
    targets: [
        .target(name: "CoffeeCore", swiftSettings: swiftSettings),
        // For previews and for seeding the store. Release builds contain only the small mocks.
        .target(name: "CoffeeSampleData", dependencies: ["CoffeeCore"], swiftSettings: swiftSettings),
        .testTarget(name: "CoffeeCoreTests", dependencies: ["CoffeeCore"], swiftSettings: swiftSettings),
    ]
)

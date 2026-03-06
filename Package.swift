// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "KTAutoIntents",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
    ],
    products: [
        // The runtime library that iOS apps add via SPM
        .library(
            name: "KTAutoIntents",
            targets: ["KTAutoIntents"]
        ),
        // The CLI code-generator tool
        .executable(
            name: "KTAutoIntentsCLI",
            targets: ["KTAutoIntentsCLI"]
        ),
    ],
    dependencies: [
        .package(
            url: "https://github.com/apple/swift-argument-parser",
            from: "1.3.0"
        ),
    ],
    targets: [
        // MARK: - Runtime Library (iOS 17+ / macOS 14+)
        // Adopt `AutoIntentable` on your @Model types. Zero network calls.
        .target(
            name: "KTAutoIntents",
            path: "Sources/KTAutoIntents",
            swiftSettings: [
                .enableExperimentalFeature("StrictConcurrency"),
            ]
        ),

        // MARK: - Generator Logic Library (macOS 14+)
        // Contains the parser, LLM clients, and code generator.
        .target(
            name: "KTAutoIntentsGenerator",
            path: "Sources/KTAutoIntentsGenerator",
            swiftSettings: [
                .enableExperimentalFeature("StrictConcurrency"),
            ]
        ),

        // MARK: - CLI Executable
        .executableTarget(
            name: "KTAutoIntentsCLI",
            dependencies: [
                "KTAutoIntentsGenerator",
                .product(name: "ArgumentParser", package: "swift-argument-parser"),
            ],
            path: "Sources/KTAutoIntentsCLI"
        ),

        // MARK: - Tests
        // Tests require Xcode.app to provide XCTest.
        // Open this package in Xcode and run the test schemes from there.
        .testTarget(
            name: "KTAutoIntentsGeneratorTests",
            dependencies: ["KTAutoIntentsGenerator"],
            path: "Tests/KTAutoIntentsGeneratorTests",
            resources: [
                .copy("Fixtures")
            ]
        ),
        .testTarget(
            name: "KTAutoIntentsTests",
            dependencies: ["KTAutoIntents"],
            path: "Tests/KTAutoIntentsTests"
        ),
    ]
)

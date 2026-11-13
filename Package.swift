// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Clipbook",
    platforms: [.macOS(.v26)],
    targets: [
        // Rules and data logic with no SwiftUI, so tests run without the app.
        .target(name: "ClipbookKit"),
        .executableTarget(
            name: "Clipbook",
            dependencies: ["ClipbookKit"],
            // App code runs on the main thread unless you say otherwise.
            swiftSettings: [.defaultIsolation(MainActor.self)]
        ),
        .executableTarget(name: "ClipbookChecks", dependencies: ["ClipbookKit"]),
    ]
)

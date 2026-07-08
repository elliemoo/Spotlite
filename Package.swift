// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Spotlite",
    platforms: [
        .macOS(.v14)
    ],
    targets: [
        // Capture logic + pure region geometry (unit-testable without a live screen)
        .target(name: "CaptureEngine"),

        // Click-drag selection overlay (AppKit)
        .target(name: "SelectionOverlay", dependencies: ["CaptureEngine"]),

        // Standalone window that live-mirrors the selected region
        .target(name: "MirrorWindow", dependencies: ["CaptureEngine"]),

        // App shell
        .executableTarget(
            name: "Spotlite",
            dependencies: ["CaptureEngine", "SelectionOverlay", "MirrorWindow"],
            path: "Sources/App"
        ),

        .testTarget(name: "CaptureEngineTests", dependencies: ["CaptureEngine"]),
    ]
)

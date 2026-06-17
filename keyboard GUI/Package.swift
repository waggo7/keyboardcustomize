// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "KeyboardGUI",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(name: "KeyboardGUICore", targets: ["KeyboardGUICore"]),
        .executable(name: "KeyboardGUI", targets: ["KeyboardGUI"])
    ],
    dependencies: [],
    targets: [
        .target(name: "KeyboardGUICore"),
        .executableTarget(
            name: "KeyboardGUI",
            dependencies: ["KeyboardGUICore"]
        ),
        .testTarget(
            name: "KeyboardGUICoreTests",
            dependencies: ["KeyboardGUICore"]
        )
    ]
)

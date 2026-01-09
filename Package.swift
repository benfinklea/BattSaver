// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "BattSaver",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "BattSaver", targets: ["BattSaver"])
    ],
    targets: [
        .executableTarget(
            name: "BattSaver",
            path: "Sources"
        )
    ]
)

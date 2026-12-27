// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "BluetoothLESpam",
    platforms: [
        .iOS(.v17)
    ],
    products: [
        .library(
            name: "BluetoothLESpam",
            targets: ["BluetoothLESpam"]
        )
    ],
    targets: [
        .target(
            name: "BluetoothLESpam",
            path: "Sources"
        ),
        .testTarget(
            name: "BluetoothLESpamTests",
            dependencies: ["BluetoothLESpam"],
            path: "Tests"
        )
    ]
)

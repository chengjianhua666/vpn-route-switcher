// swift-tools-version: 6.3

import PackageDescription

let package = Package(
    name: "VPNRouteSwitcher",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "VPNRouteSwitcher",
            path: "VPNRouteSwitcher"
        )
    ]
)

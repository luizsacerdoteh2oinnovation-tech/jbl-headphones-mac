// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "JBLHeadphones",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(name: "JBLHeadphones", path: "Sources/JBLHeadphones")
    ]
)

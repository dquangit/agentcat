// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "AgentCat",
    platforms: [.macOS(.v15)],
    targets: [
        .target(name: "AgentCatCore"),
        .executableTarget(name: "agentcat-hook", dependencies: ["AgentCatCore"]),
        .executableTarget(name: "AgentCat", dependencies: ["AgentCatCore"]),
        .testTarget(name: "AgentCatCoreTests", dependencies: ["AgentCatCore"]),
    ]
)

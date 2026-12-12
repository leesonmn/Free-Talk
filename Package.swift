// swift-tools-version: 6.2
import PackageDescription

// Free Talk builds the public modules only. No private packages or credentials.
let remoteMicDependencies: [Target.Dependency] = [
    "AudioExceptionGuard", "AppleRemoteSupport", "AppleRemoteAudioCore",
    "AppleRemoteHCIProtocol", "AppleRemotePacketLogger", "SayAllMCPKit",
    "SayAllMacRemoteCore", "SayAllMacRemoteUI"
]
let remoteMicTestDependencies: [Target.Dependency] = [
    "RemoteMic", "AppleRemoteAudioCore", "AppleRemotePacketLogger", "SayAllMacRemoteCore"
]
let remoteMicSwiftSettings: [SwiftSetting] = [.define("SAYALL_PHONE_POINTER_EVENTS")]
let packageTargets: [Target] = [
    .target(name: "SayAllMacRemoteCore", path: "Sources/PublicRemoteCompatibility/Core"),
    .target(name: "SayAllMacRemoteUI", dependencies: ["SayAllMacRemoteCore"], path: "Sources/PublicRemoteCompatibility/UI")
]

let package = Package(
    name: "FreeTalk",
    platforms: [.macOS(.v14)],
    products: [
        .executable(
            name: "RemoteMic",
            targets: ["RemoteMic"]
        ),
        .executable(
            name: "SayAllMCP",
            targets: ["SayAllMCP"]
        ),
        .executable(
            name: "AppleRemoteHCIService",
            targets: ["AppleRemoteHCIService"]
        ),
    ],
    dependencies: [],
    targets: packageTargets + [
        .executableTarget(
            name: "RemoteMic",
            dependencies: remoteMicDependencies,
            path: "Sources/RemoteMic",
            swiftSettings: remoteMicSwiftSettings,
            linkerSettings: [
                .linkedFramework("Network"),
            ]
        ),
        .target(
            name: "AudioExceptionGuard",
            path: "Sources/AudioExceptionGuard",
            publicHeadersPath: "include"
        ),
        .target(
            name: "AppleRemoteSupport",
            path: "Sources/AppleRemoteSupport",
            publicHeadersPath: "include",
            linkerSettings: [
                .linkedFramework("CoreFoundation"),
                .linkedFramework("IOKit"),
            ]
        ),
        .target(
            name: "AppleRemoteAudioCore",
            path: "Sources/AppleRemoteAudioCore"
        ),
        .target(
            name: "AppleRemoteHCIProtocol",
            path: "Sources/AppleRemoteHCIProtocol"
        ),
        .target(
            name: "AppleRemotePacketLogger",
            dependencies: ["AppleRemoteAudioCore", "AppleRemoteHCIProtocol"],
            path: "Sources/AppleRemoteAudioCapture",
            exclude: ["AppleRemoteVoiceController.swift", "main.swift"],
            sources: ["SayAllBTPacketLoggerClient.swift"],
            linkerSettings: [
                .linkedFramework("Security"),
            ]
        ),
        .executableTarget(
            name: "AppleRemoteAudioCapture",
            dependencies: ["AppleRemoteAudioCore", "AppleRemotePacketLogger"],
            path: "Sources/AppleRemoteAudioCapture",
            exclude: ["SayAllBTPacketLoggerClient.swift"],
            linkerSettings: [
                .linkedFramework("IOKit"),
                .linkedFramework("Network"),
                .linkedFramework("Security"),
            ]
        ),
        .executableTarget(
            name: "AppleRemoteHCIService",
            dependencies: ["AppleRemoteHCIProtocol"],
            path: "Sources/AppleRemoteHCIService",
            linkerSettings: [
                .linkedFramework("Security"),
            ]
        ),
        .target(
            name: "SayAllMCPKit",
            path: "Sources/SayAllMCPKit"
        ),
        .executableTarget(
            name: "SayAllMCP",
            dependencies: ["SayAllMCPKit"],
            path: "Sources/SayAllMCP"
        ),
        .testTarget(
            name: "RemoteMicTests",
            dependencies: remoteMicTestDependencies + ["SayAllMCPKit", "AppleRemoteHCIProtocol"],
            path: "Tests/RemoteMicTests",
            // This suite exercises internal source-only BLE hooks. Distribution binaries do not export them.
            exclude: ["WatchBluetoothVoiceJourneyTests.swift"],
            swiftSettings: remoteMicSwiftSettings
        ),
    ],
    swiftLanguageModes: [.v5]
)

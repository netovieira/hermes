// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "HermesServer",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "HermesServer", targets: ["HermesServer"]),
    ],
    dependencies: [],
    targets: [
        .target(
            name: "CHermesEngine",
            path: "Sources/CHermesEngine",
            publicHeadersPath: "."
        ),
        .executableTarget(
            name: "HermesServer",
            dependencies: ["CHermesEngine"],
            path: "Sources/HermesServer",
            linkerSettings: [
                .unsafeFlags([
                    "-L../../../hermes-forks/Sunshine/build",
                    "-lhermes_engine",
                    "-L../../../hermes-forks/Sunshine/build/_deps/boost-build/libs/log",
                    "-lboost_log",
                    "-L../../../hermes-forks/Sunshine/build/_deps/boost-build/libs/filesystem",
                    "-lboost_filesystem",
                    "-L../../../hermes-forks/Sunshine/build/_deps/boost-build/libs/program_options",
                    "-lboost_program_options",
                    "-L../../../hermes-forks/Sunshine/build/_deps/boost-build/libs/thread",
                    "-lboost_thread",
                    "-L../../../hermes-forks/Sunshine/build/_deps/boost-build/libs/date_time",
                    "-lboost_date_time",
                    "-L../../../hermes-forks/Sunshine/build/_deps/boost-build/libs/chrono",
                    "-lboost_chrono",
                    "-L../../../hermes-forks/Sunshine/build/_deps/boost-build/libs/context",
                    "-lboost_context",
                    "-L../../../hermes-forks/Sunshine/build/_deps/boost-build/libs/atomic",
                    "-lboost_atomic",
                    "-L../../../hermes-forks/Sunshine/build/_deps/libvirtualhid-build/src",
                    "-lvirtualhid",
                    "-L../../../hermes-forks/Sunshine/build/_deps/ffmpeg-v2026.1207.15500/Darwin-arm64-ffmpeg-encode/ffmpeg/lib",
                    "-lavcodec",
                    "-lavutil",
                    "-lswscale",
                    "-lc++",
                    "-lz", "-lbz2", "-llzma",
                    "-Xlinker", "-framework", "-Xlinker", "ScreenCaptureKit",
                    "-Xlinker", "-framework", "-Xlinker", "AppKit",
                    "-Xlinker", "-framework", "-Xlinker", "CoreMedia",
                    "-Xlinker", "-framework", "-Xlinker", "CoreVideo",
                    "-Xlinker", "-framework", "-Xlinker", "CoreGraphics",
                    "-Xlinker", "-framework", "-Xlinker", "Foundation",
                    "-Xlinker", "-framework", "-Xlinker", "IOKit",
                    "-Xlinker", "-framework", "-Xlinker", "AVFoundation",
                ]),
            ]
        ),
    ]
)

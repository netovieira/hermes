// swift-tools-version:5.9
import PackageDescription

// Spike 0 do Hermes — utilitário isolado para validar os dois maiores riscos
// antes de forkar Sunshine/Moonlight. Requer macOS 13+ (ScreenCaptureKit com
// captura de janela isolada via SCContentFilter(desktopIndependentWindow:)).
let package = Package(
    name: "hermes-spike0",
    platforms: [
        .macOS(.v13)
    ],
    targets: [
        .executableTarget(
            name: "hermes-spike0",
            path: "Sources/hermes-spike0"
        )
    ]
)

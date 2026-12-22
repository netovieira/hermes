import Foundation
import AppKit
import CoreMedia
import ScreenCaptureKit

/// Helpers compartilhados entre `record` e `multi`: resolução do filtro de
/// janela, cálculo de pixels (Retina) e configuração da SCStream.
enum StreamSupport {
    /// Encontra o SCWindow correspondente ao id e cria o filtro de janela isolada.
    /// `SCContentFilter(desktopIndependentWindow:)` requer macOS 13+.
    static func makeFilter(for windowID: CGWindowID) async throws -> (filter: SCContentFilter, window: SCWindow) {
        let windows = try await WindowCatalog.shareableWindows()
        guard let window = windows.first(where: { $0.windowID == windowID }) else {
            let sample = windows.filter(\.isOnScreen).prefix(12).map { String($0.windowID) }.joined(separator: ", ")
            throw SpikeError(
                "window \(windowID) is not shareable through ScreenCaptureKit. " +
                "Run `hermes-spike0 list` and pick a row with share=yes. (some shareable ids: \(sample))"
            )
        }
        let filter = SCContentFilter(desktopIndependentWindow: window)
        return (filter, window)
    }

    /// Fator de escala do display principal (2 em Retina, 1 em não-Retina).
    /// Em múltiplos monitores com escalas diferentes, use `--scale <n>` para
    /// sobrescrever — a janela do SCWindow vem em points com origem no topo,
    /// enquanto NSScreen usa origem embaixo; não misturamos as coordenadas aqui.
    static func backingScale(for window: SCWindow, override: Int?) -> Double {
        if let override, override > 0 {
            return Double(override)
        }
        return Double(NSScreen.main?.backingScaleFactor ?? 2.0)
    }

    /// Dimensões em pixels físicos, arredondadas para par (exigência de codecs 4:2:0).
    static func pixelSize(for window: SCWindow, scale: Double) -> (width: Int, height: Int) {
        (evenPixelDimension(Double(window.frame.width) * scale), evenPixelDimension(Double(window.frame.height) * scale))
    }

    private static func evenPixelDimension(_ value: Double) -> Int {
        let rounded = max(2, Int(value.rounded()))
        return rounded - (rounded % 2)
    }

    /// Configuração de captura com taxa de quadros e resolução próprias da janela.
    static func makeConfiguration(width: Int, height: Int, fps: Int) -> SCStreamConfiguration {
        let config = SCStreamConfiguration()
        config.width = width
        config.height = height
        config.minimumFrameInterval = CMTime(value: 1, timescale: CMTimeScale(max(1, fps)))
        config.pixelFormat = kCVPixelFormatType_32BGRA
        config.queueDepth = 5
        config.showsCursor = true
        config.capturesAudio = false
        return config
    }
}

/// Subcomando `permissions`.
enum PermissionsCommand {
    static func run() {
        let granted = ScreenPermission.isGranted()
        Output.info("screen recording permission: \(granted ? "granted" : "NOT granted")")
        if !granted {
            _ = ScreenPermission.request()
            Output.info(
                "Se o diálogo não apareceu: Ajustes do Sistema → Privacidade e Segurança → Gravação de Tela → habilite o Terminal."
            )
            Output.info("Depois de habilitar, rode o comando novamente.")
        }
    }
}

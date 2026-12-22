import Foundation
import CoreGraphics
import ScreenCaptureKit

/// Janela conhecida pelo Spike 0, combinando a visão do CGWindowList com a do
/// ScreenCaptureKit. `shareable == true` significa que o SCWindow correspondente
/// existe e pode ser usado em `SCContentFilter(desktopIndependentWindow:)`.
struct WindowRecord: Codable {
    let id: UInt32
    let pid: Int32
    let app: String
    let title: String
    let layer: Int
    let x: Double
    let y: Double
    let width: Double
    let height: Double
    let onScreen: Bool
    let shareable: Bool
    let active: Bool
}

/// Catálogo de janelas — somente leitura, sem captura.
enum WindowCatalog {
    /// Lê o CGWindowList (inclui popups/menus, que costumam ser janelas de
    /// camada superior do mesmo processo). `onScreenOnly` evita listar milhares
    /// de janelas fora da tela.
    static func coreGraphicsWindows(onScreenOnly: Bool) -> [[String: Any]] {
        let options: CGWindowListOption = onScreenOnly
            ? [.optionOnScreenOnly, .excludeDesktopElements]
            : [.optionAll, .excludeDesktopElements]
        guard let raw = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] else {
            return []
        }
        return raw
    }

    /// Lê os SCWindow disponíveis para captura (exige permissão de gravação de tela).
    static func shareableWindows() async throws -> [SCWindow] {
        do {
            let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
            return content.windows
        } catch {
            let nsError = error as NSError
            throw SpikeError(
                "ScreenCaptureKit failed to list shareable content (\(nsError.domain) \(nsError.code)): \(nsError.localizedDescription). " +
                "Se a permissão de gravação de tela não foi concedida, rode `hermes-spike0 permissions`."
            )
        }
    }

    /// Monta a lista unificada (SC + CG), ordenada por app e camada.
    static func snapshot(onScreenOnly: Bool = true) async throws -> [WindowRecord] {
        let cgWindows = coreGraphicsWindows(onScreenOnly: onScreenOnly)
        var cgById: [UInt32: [String: Any]] = [:]
        for info in cgWindows {
            if let number = info[kCGWindowNumber as String] as? UInt32 {
                cgById[number] = info
            }
        }

        let scWindows = try await shareableWindows()
        var records: [WindowRecord] = []
        var seen = Set<UInt32>()

        for window in scWindows {
            seen.insert(window.windowID)
            let cg = cgById[window.windowID]
            let frame = window.frame

            // O CGWindowList é a fonte do layer (necessário para identificar popups).
            let layer = (cg?[kCGWindowLayer as String] as? Int) ?? window.windowLayer
            let cgTitle = (cg?[kCGWindowName as String] as? String) ?? ""
            let cgOwner = (cg?[kCGWindowOwnerName as String] as? String) ?? ""

            // `SCWindow.isActive` só existe a partir do macOS 13.1; o pacote declara
            // macOS 13.0 como mínimo, então degradamos para "desconhecido" (false).
            let active: Bool
            if #available(macOS 13.1, *) {
                active = window.isActive
            } else {
                active = false
            }

            records.append(
                WindowRecord(
                    id: window.windowID,
                    pid: window.owningApplication?.processID ?? 0,
                    app: window.owningApplication?.applicationName ?? cgOwner,
                    title: (window.title?.isEmpty == false ? window.title : cgTitle) ?? "",
                    layer: layer,
                    x: Double(frame.origin.x),
                    y: Double(frame.origin.y),
                    width: Double(frame.width),
                    height: Double(frame.height),
                    onScreen: window.isOnScreen,
                    shareable: true,
                    active: active
                )
            )
        }

        // Janelas visíveis no CGWindowList mas ausentes do ScreenCaptureKit
        // (ex.: overlays de sistema, alguns popups) entram marcadas como não capturáveis.
        for info in cgWindows {
            guard let number = info[kCGWindowNumber as String] as? UInt32, !seen.contains(number) else { continue }
            let bounds: CGRect = {
                guard let dict = info[kCGWindowBounds as String] as? NSDictionary else { return .zero }
                return CGRect(dictionaryRepresentation: dict as CFDictionary) ?? .zero
            }()
            records.append(
                WindowRecord(
                    id: number,
                    pid: (info[kCGWindowOwnerPID as String] as? Int32) ?? 0,
                    app: (info[kCGWindowOwnerName as String] as? String) ?? "",
                    title: (info[kCGWindowName as String] as? String) ?? "",
                    layer: (info[kCGWindowLayer as String] as? Int) ?? 0,
                    x: Double(bounds.origin.x),
                    y: Double(bounds.origin.y),
                    width: Double(bounds.width),
                    height: Double(bounds.height),
                    onScreen: (info[kCGWindowIsOnscreen as String] as? Bool) ?? false,
                    shareable: false,
                    active: false
                )
            )
        }

        return records.sorted {
            if $0.pid != $1.pid { return $0.pid < $1.pid }
            if $0.layer != $1.layer { return $0.layer < $1.layer }
            return $0.id < $1.id
        }
    }

    /// Imprime a tabela legível por humanos.
    static func printTable(_ records: [WindowRecord]) {
        let header = "id        layer  pid    share  size         app / title"
        Output.info(header)
        Output.info(String(repeating: "-", count: header.count + 24))
        for record in records {
            let id = String(record.id).padding(toLength: 9, withPad: " ", startingAt: 0)
            let layer = String(record.layer).padding(toLength: 6, withPad: " ", startingAt: 0)
            let pid = String(record.pid).padding(toLength: 6, withPad: " ", startingAt: 0)
            let share = (record.shareable ? "yes" : "no ").padding(toLength: 7, withPad: " ", startingAt: 0)
            let size = "\(Int(record.width))x\(Int(record.height))".padding(toLength: 12, withPad: " ", startingAt: 0)
            let title = record.title.isEmpty ? "(sem título)" : record.title
            Output.info("\(id) \(layer) \(pid) \(share) \(size) \(record.app) — \(title)")
        }
        if records.contains(where: { !$0.shareable }) {
            Output.info("")
            Output.info("Linhas com share=no aparecem no CGWindowList mas não no ScreenCaptureKit (não capturáveis isoladamente).")
        }
    }
}

/// Subcomando `list`.
enum ListCommand {
    static func run(_ arguments: Arguments) async throws {
        guard ScreenPermission.explainIfMissing() else {
            throw SpikeError("screen recording permission required to list shareable windows")
        }

        var records = try await WindowCatalog.snapshot()
        if let owner = arguments.string("owner")?.lowercased() {
            records = records.filter {
                $0.app.lowercased().contains(owner) || $0.title.lowercased().contains(owner)
            }
        }
        if arguments.has("shareable-only") {
            records = records.filter(\.shareable)
        }

        if arguments.has("json") {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(records)
            Output.info(String(decoding: data, as: UTF8.self))
        } else {
            WindowCatalog.printTable(records)
        }
    }
}

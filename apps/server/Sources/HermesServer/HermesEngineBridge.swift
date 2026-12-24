import Foundation
import CHermesEngine
import os.log

/// Ponte entre a camada Swift do app Hermes e a API C do motor Sunshine
/// (`libhermes_engine.a`). Todas as chamadas ao motor passam por aqui.
final class HermesEngineBridge {

    private let log = OSLog(subsystem: "dev.theroverse.hermes.server", category: "EngineBridge")

    /// Inicia o motor Hermes (core do Sunshine vinculado estaticamente).
    func start() throws {
        os_log(.info, log: log, "Iniciando motor Hermes via ponte C")

        let result = hermes_engine_init()
        guard result.rawValue == HERMES_OK else {
            throw EngineError.initializationFailed(code: Int(result.rawValue))
        }

        os_log(.info, log: log, "Motor Hermes iniciado")
    }

    /// Encerra o motor e libera recursos.
    func stop() {
        os_log(.info, log: log, "Encerrando motor Hermes")
        hermes_engine_shutdown()
    }

    // MARK: - Permissões do macOS

    /// Solicita uma permissão do macOS (Gravação de Tela ou Acessibilidade).
    /// O resultado chega via callback de eventos (HERMES_EVENT_PERMISSION_CHANGED).
    func requestPermission(_ key: Int) throws {
        let result = hermes_engine_request_permission(Int32(key))
        guard result.rawValue == HERMES_OK else {
            throw EngineError.requestFailed(code: Int(result.rawValue))
        }
    }

    /// Consulta o estado atual de uma permissão.
    func permissionState(_ key: Int) -> PermissionState {
        let state = hermes_engine_permission_state(Int32(key))
        return PermissionState(rawValue: Int(state.rawValue)) ?? .unknown
    }

    // MARK: - Descoberta e conexão

    func rescanDevices() throws {
        let result = hermes_engine_rescan_devices()
        guard result.rawValue == HERMES_OK else {
            throw EngineError.rescanFailed(code: Int(result.rawValue))
        }
    }

    func connect(to deviceId: String) throws {
        let result = deviceId.withCString { ptr in
            hermes_engine_connect(ptr)
        }
        guard result.rawValue == HERMES_OK else {
            throw EngineError.connectFailed(code: Int(result.rawValue))
        }
    }

    func disconnect() throws {
        let result = hermes_engine_disconnect()
        guard result.rawValue == HERMES_OK else {
            throw EngineError.disconnectFailed(code: Int(result.rawValue))
        }
    }

    // MARK: - Apps e janelas

    func openApp(_ appId: UInt64) throws {
        let result = hermes_engine_open_app(appId)
        guard result.rawValue == HERMES_OK else {
            throw EngineError.openAppFailed(code: Int(result.rawValue))
        }
    }

    func openWindow(_ windowId: UInt64) throws {
        let result = hermes_engine_open_window(windowId)
        guard result.rawValue == HERMES_OK else {
            throw EngineError.openWindowFailed(code: Int(result.rawValue))
        }
    }

    func controlWindow(_ windowId: UInt64, action: WindowControlAction) throws {
        let result = hermes_engine_control_window(windowId, hermes_window_control_action_t(rawValue: action.rawValue))
        guard result.rawValue == HERMES_OK else {
            throw EngineError.controlWindowFailed(code: Int(result.rawValue))
        }
    }

    // MARK: - Catálogo (apps e janelas)

    /// Lista aplicativos instalados no Mac.
    func listApps() throws -> [AppDescriptor] {
        var count: Int = 256
        var buffer = [hermes_app_desc_t](repeating: hermes_app_desc_t(), count: count)
        let result = buffer.withUnsafeMutableBufferPointer { ptr in
            hermes_engine_list_apps(ptr.baseAddress, &count)
        }
        guard result.rawValue == HERMES_OK else {
            throw EngineError.listAppsFailed(code: Int(result.rawValue))
        }
        return Array(buffer.prefix(Int(count))).map { AppDescriptor(from: $0) }
    }

    /// Lista janelas abertas capturáveis no Mac.
    func listWindows() throws -> [WindowDescriptor] {
        var count: Int = 256
        var buffer = [hermes_window_desc_t](repeating: hermes_window_desc_t(), count: count)
        let result = buffer.withUnsafeMutableBufferPointer { ptr in
            hermes_engine_list_windows(ptr.baseAddress, &count)
        }
        guard result.rawValue == HERMES_OK else {
            throw EngineError.listWindowsFailed(code: Int(result.rawValue))
        }
        return Array(buffer.prefix(Int(count))).map { WindowDescriptor(from: $0) }
    }

    // MARK: - Eventos

    // TODO: registro de callback de eventos quando hermes_event_t for importável no Swift
    // (contém união C que não mapeia diretamente).
}

// MARK: - Tipos auxiliares

enum PermissionState: Int {
    case unknown = 0
    case denied = 1
    case granted = 2
}

enum WindowControlAction: UInt32 {
    case focus = 0
    case minimize = 1
    case restore = 2
    case close = 3
}

struct AppDescriptor {
    let id: UInt64
    let name: String
    let bundleIdentifier: String
    let running: Bool

    init(from c: hermes_app_desc_t) {
        var c = c
        self.id = c.id
        self.name = withUnsafePointer(to: &c.name) {
            String(cString: UnsafeRawPointer($0).assumingMemoryBound(to: CChar.self))
        }
        self.bundleIdentifier = withUnsafePointer(to: &c.bundle_identifier) {
            String(cString: UnsafeRawPointer($0).assumingMemoryBound(to: CChar.self))
        }
        self.running = c.running
    }
}

struct WindowDescriptor {
    let id: UInt64
    let title: String
    let appName: String
    let bundleIdentifier: String
    let x: Int32
    let y: Int32
    let width: Int32
    let height: Int32
    let layer: Int32

    init(from c: hermes_window_desc_t) {
        var c = c
        self.id = c.id
        self.title = withUnsafePointer(to: &c.title) {
            String(cString: UnsafeRawPointer($0).assumingMemoryBound(to: CChar.self))
        }
        self.appName = withUnsafePointer(to: &c.app_name) {
            String(cString: UnsafeRawPointer($0).assumingMemoryBound(to: CChar.self))
        }
        self.bundleIdentifier = withUnsafePointer(to: &c.bundle_identifier) {
            String(cString: UnsafeRawPointer($0).assumingMemoryBound(to: CChar.self))
        }
        self.x = c.x
        self.y = c.y
        self.width = c.width
        self.height = c.height
        self.layer = c.layer
    }
}

enum EngineError: Error {
    case initializationFailed(code: Int)
    case requestFailed(code: Int)
    case rescanFailed(code: Int)
    case connectFailed(code: Int)
    case disconnectFailed(code: Int)
    case openAppFailed(code: Int)
    case openWindowFailed(code: Int)
    case controlWindowFailed(code: Int)
    case listAppsFailed(code: Int)
    case listWindowsFailed(code: Int)
}

// Códigos de erro C
let HERMES_OK: Int32 = 0
let HERMES_ERROR_INVALID_ARG: Int32 = 1
let HERMES_ERROR_NOT_CONNECTED: Int32 = 2
let HERMES_ERROR_PERMISSION_DENIED: Int32 = 3
let HERMES_ERROR_NOT_FOUND: Int32 = 4
let HERMES_ERROR_INTERNAL: Int32 = 5

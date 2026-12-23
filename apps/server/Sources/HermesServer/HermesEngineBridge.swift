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
        guard result == HERMES_OK else {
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
        guard result == HERMES_OK else {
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
        guard result == HERMES_OK else {
            throw EngineError.rescanFailed(code: Int(result.rawValue))
        }
    }

    func connect(to deviceId: String) throws {
        let result = deviceId.withCString { ptr in
            hermes_engine_connect(ptr)
        }
        guard result == HERMES_OK else {
            throw EngineError.connectFailed(code: Int(result.rawValue))
        }
    }

    func disconnect() throws {
        let result = hermes_engine_disconnect()
        guard result == HERMES_OK else {
            throw EngineError.disconnectFailed(code: Int(result.rawValue))
        }
    }

    // MARK: - Apps e janelas

    func openApp(_ appId: UInt64) throws {
        let result = hermes_engine_open_app(appId)
        guard result == HERMES_OK else {
            throw EngineError.openAppFailed(code: Int(result.rawValue))
        }
    }

    func openWindow(_ windowId: UInt64) throws {
        let result = hermes_engine_open_window(windowId)
        guard result == HERMES_OK else {
            throw EngineError.openWindowFailed(code: Int(result.rawValue))
        }
    }

    func controlWindow(_ windowId: UInt64, action: WindowControlAction) throws {
        let result = hermes_engine_control_window(windowId, hermes_window_control_action_t(rawValue: action.rawValue))
        guard result == HERMES_OK else {
            throw EngineError.controlWindowFailed(code: Int(result.rawValue))
        }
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

enum EngineError: Error {
    case initializationFailed(code: Int)
    case requestFailed(code: Int)
    case rescanFailed(code: Int)
    case connectFailed(code: Int)
    case disconnectFailed(code: Int)
    case openAppFailed(code: Int)
    case openWindowFailed(code: Int)
    case controlWindowFailed(code: Int)
}

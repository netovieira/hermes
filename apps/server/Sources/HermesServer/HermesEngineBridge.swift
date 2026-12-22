import Foundation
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
            throw EngineError.initializationFailed(code: Int(result))
        }

        // Registra o callback de eventos para receber notificações do motor.
        hermes_engine_set_event_callback(eventCallback, nil)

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
            throw EngineError.requestFailed(code: Int(result))
        }
    }

    /// Consulta o estado atual de uma permissão.
    func permissionState(_ key: Int) -> PermissionState {
        let state = hermes_engine_permission_state(Int32(key))
        return PermissionState(rawValue: Int(state)) ?? .unknown
    }

    // MARK: - Descoberta e conexão

    func rescanDevices() throws {
        let result = hermes_engine_rescan_devices()
        guard result == HERMES_OK else {
            throw EngineError.rescanFailed(code: Int(result))
        }
    }

    func connect(to deviceId: String) throws {
        let result = deviceId.withCString { ptr in
            hermes_engine_connect(ptr)
        }
        guard result == HERMES_OK else {
            throw EngineError.connectFailed(code: Int(result))
        }
    }

    func disconnect() throws {
        let result = hermes_engine_disconnect()
        guard result == HERMES_OK else {
            throw EngineError.disconnectFailed(code: Int(result))
        }
    }

    // MARK: - Apps e janelas

    func openApp(_ appId: UInt64) throws {
        let result = hermes_engine_open_app(appId)
        guard result == HERMES_OK else {
            throw EngineError.openAppFailed(code: Int(result))
        }
    }

    func openWindow(_ windowId: UInt64) throws {
        let result = hermes_engine_open_window(windowId)
        guard result == HERMES_OK else {
            throw EngineError.openWindowFailed(code: Int(result))
        }
    }

    func controlWindow(_ windowId: UInt64, action: WindowControlAction) throws {
        let result = hermes_engine_control_window(windowId, action.rawValue)
        guard result == HERMES_OK else {
            throw EngineError.controlWindowFailed(code: Int(result))
        }
    }

    // MARK: - Eventos

    /// Callback C registrado no motor. O Swift recebe eventos aqui e pode
    /// despachá-los para a camada de controle (futuramente via ponte para a
    /// casca React).
    private let eventCallback: @convention(c) (UnsafePointer<HermesEvent>?, UnsafeMutableRawPointer?) -> Void = { eventPtr, _ in
        guard let eventPtr = eventPtr else { return }
        let event = eventPtr.pointee
        os_log(.info, log: OSLog(subsystem: "dev.theroverse.hermes.server", category: "EngineBridge"),
               "Evento do motor: tipo=%d", event.type)
        // TODO: despachar evento para a camada de controle (sidecar/ponte para React)
    }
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

// MARK: - Declarações C (importadas de hermes_engine_api.h)

// Nota: estas declarações são duplicadas aqui para evitar depender diretamente
// do header C do Swift Package Manager. Em produção, idealmente seria feito
// via modulemap ou bridging header.

@discardableResult
func hermes_engine_init() -> Int32

func hermes_engine_shutdown()

func hermes_engine_set_event_callback(_ callback: @convention(c) (UnsafePointer<HermesEvent>?, UnsafeMutableRawPointer?) -> Void, _ user_ctx: UnsafeMutableRawPointer?)

@discardableResult
func hermes_engine_request_permission(_ key: Int32) -> Int32

func hermes_engine_permission_state(_ key: Int32) -> Int32

@discardableResult
func hermes_engine_rescan_devices() -> Int32

@discardableResult
func hermes_engine_connect(_ device_id: UnsafePointer<CChar>?) -> Int32

@discardableResult
func hermes_engine_disconnect() -> Int32

@discardableResult
func hermes_engine_open_app(_ app_id: UInt64) -> Int32

@discardableResult
func hermes_engine_open_window(_ window_id: UInt64) -> Int32

@discardableResult
func hermes_engine_control_window(_ window_id: UInt64, _ action: UInt32) -> Int32

void hermes_engine_set_clipboard_policy(_ enabled: Bool, _ text: Bool, _ image: Bool)

// Estruturas C (espelho de hermes_engine_api.h)
struct HermesEvent {
    var type: UInt32
    var payload: HermesEventPayload
}

struct HermesEventPayload {
    // União simplificada; apenas session está presente nesta versão inicial.
    var session: HermesEventSession
}

struct HermesEventSession {
    var id: UInt64
    var state: UInt32
    var device_name: (CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar,
                      CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar,
                      CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar,
                      CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar,
                      CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar,
                      CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar,
                      CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar,
                      CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar,
                      CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar,
                      CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar)
}

// Códigos de erro C
let HERMES_OK: Int32 = 0
let HERMES_ERROR_INVALID_ARG: Int32 = 1
let HERMES_ERROR_NOT_CONNECTED: Int32 = 2
let HERMES_ERROR_PERMISSION_DENIED: Int32 = 3
let HERMES_ERROR_NOT_FOUND: Int32 = 4
let HERMES_ERROR_INTERNAL: Int32 = 5

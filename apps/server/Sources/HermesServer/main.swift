import Cocoa
import os.log

/// Ponto de entrada do servidor Hermes no macOS.
///
/// O app Hermes é um aplicativo nativo macOS distribuído como `.dmg`. Ele
/// vincula o motor Sunshine (fork) como biblioteca estática (`libhermes_engine.a`)
/// e expõe a porta HermesEngine para a casca React (plano de controle).
///
/// As permissões de macOS (Gravação de Tela e Acessibilidade) são concedidas
/// ao Hermes.app — nunca ao Sunshine como processo separado, porque não existe
/// processo separado do Sunshine.
@main
struct HermesServerApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate

    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}

/// Delegado do aplicativo. Gerencia o ciclo de vida do motor Hermes.
final class AppDelegate: NSObject, NSApplicationDelegate {

    private let log = OSLog(subsystem: "dev.theroverse.hermes.server", category: "AppDelegate")
    private var engineBridge: HermesEngineBridge?

    func applicationDidFinishLaunching(_ notification: Notification) {
        os_log(.info, log: log, "Hermes server iniciando")

        // O motor Sunshine é vinculado estaticamente; a ponte Obj-C++ expõe
        // a API C hermes_engine_* para a camada Swift.
        engineBridge = HermesEngineBridge()

        do {
            try engineBridge?.start()
            os_log(.info, log: log, "Motor Hermes iniciado com sucesso")
        } catch {
            os_log(.error, log: log, "Falha ao iniciar o motor Hermes: %{public}@", error.localizedDescription)
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        os_log(.info, log: log, "Hermes server encerrando")
        engineBridge?.stop()
    }
}

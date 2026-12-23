import Foundation
import os.log

/// Ponto de entrada do servidor Hermes no macOS.
///
/// O app Hermes é um aplicativo nativo macOS distribuído como `.dmg`. Ele
/// vincula o motor Sunshine (fork) como biblioteca estática (`libhermes_engine.a`)
/// e expõe a porta HermesEngine para a camada de controle.
///
/// As permissões de macOS (Gravação de Tela e Acessibilidade) são concedidas
/// ao Hermes.app — nunca ao Sunshine como processo separado, porque não existe
/// processo separado do Sunshine.
@main
struct HermesServerApp {

    static let log = OSLog(subsystem: "dev.theroverse.hermes.server", category: "App")

    static func main() {
        os_log(.info, log: log, "Hermes server iniciando")

        do {
            try HermesEngineBridge().start()
            os_log(.info, log: log, "Motor Hermes iniciado com sucesso")

            // Mantém o processo vivo enquanto o servidor está rodando.
            // Em produção, isso será substituído por um run loop ou serviço em background.
            RunLoop.current.run()
        } catch {
            os_log(.error, log: log, "Falha ao iniciar o motor Hermes: %{public}@", error.localizedDescription)
        }
    }
}

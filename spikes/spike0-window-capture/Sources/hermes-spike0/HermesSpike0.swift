import AppKit
import Foundation

/// Ponto de entrada do Spike 0.
///
/// Subcomandos:
///   list        — lista janelas (CGWindowList + ScreenCaptureKit) para identificar apps e popups
///   record      — captura UMA janela isolada e grava um .mov (Risco A: menus/popups/diálogos)
///   multi       — captura N janelas simultaneamente, uma SCStream por janela (Risco B)
///   frames      — extrai quadros PNG de um .mov gravado (revisão sem abrir QuickTime)
///   dialogs     — detecta diálogos/modais e grava só o recorte (janela ou display+crop)
///   permissions — verifica/solicita a permissão de gravação de tela
@main
struct HermesSpike0 {
    static func main() async {
        // Inicializa a conexão com o WindowServer antes de usar NSScreen/AppKit.
        // Sem isso, um binário CLI chama CGS_REQUIRE_INIT e aborta com asserção.
        _ = NSApplication.shared

        let arguments = Arguments(Array(CommandLine.arguments.dropFirst()))
        do {
            try await CommandRouter.run(arguments)
        } catch {
            Output.error("\(error)")
            exit(1)
        }
    }
}

/// Roteador simples de subcomandos.
enum CommandRouter {
    static func run(_ arguments: Arguments) async throws {
        guard let command = arguments.command else {
            printUsage()
            return
        }

        switch command {
        case "list":
            try await ListCommand.run(arguments)
        case "record":
            try await RecordCommand.run(arguments)
        case "multi":
            try await MultiCommand.run(arguments)
        case "frames":
            try await FramesCommand.run(arguments)
        case "dialogs":
            try await WatchDialogsCommand.run(arguments)
        case "permissions":
            PermissionsCommand.run()
        case "help", "--help", "-h":
            printUsage()
        default:
            Output.error("unknown command: \(command)")
            printUsage()
            exit(2)
        }
    }

    static func printUsage() {
        print(
            """
            hermes-spike0 — Spike 0 do Hermes

            Uso:
              hermes-spike0 permissions
              hermes-spike0 list [--json] [--owner <nome>] [--shareable-only]
              hermes-spike0 record --window <id> --seconds <n> [--out <arquivo.mov>] [--fps <n>] [--scale <n>]
              hermes-spike0 multi --windows <id1,id2,...> --seconds <n> [--out-dir <dir>] [--fps <n>] [--scale <n>]
              hermes-spike0 frames --input <arquivo.mov> --times <s1,s2,...> [--out-dir <dir>]
              hermes-spike0 dialogs --seconds <n> [--out-dir <dir>] [--pid <pid>] [--window <id>] [--fps <n>] [--system-owners <lista>] [--force-display] [--debug]
                (detecta diálogos do sistema e modais do app; captura a janela do diálogo ou o display inteiro como fallback e grava só o recorte; registra secure-input=0/1)

            Dica: rode `list` primeiro para descobrir o id da janela alvo.
            """
        )
    }
}

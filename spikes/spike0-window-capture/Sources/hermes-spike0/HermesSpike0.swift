import Foundation

/// Ponto de entrada do Spike 0.
///
/// Subcomandos:
///   list        — lista janelas (CGWindowList + ScreenCaptureKit) para identificar apps e popups
///   record      — captura UMA janela isolada e grava um .mov (Risco A: menus/popups/diálogos)
///   multi       — captura N janelas simultaneamente, uma SCStream por janela (Risco B)
///   permissions — verifica/solicita a permissão de gravação de tela
@main
struct HermesSpike0 {
    static func main() async {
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

            Dica: rode `list` primeiro para descobrir o id da janela alvo.
            """
        )
    }
}

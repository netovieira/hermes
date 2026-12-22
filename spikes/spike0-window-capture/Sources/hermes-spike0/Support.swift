import Foundation
import CoreGraphics

/// Erro de uso/execução do Spike 0 com mensagem legível.
struct SpikeError: Error, CustomStringConvertible {
    let description: String

    init(_ description: String) {
        self.description = description
    }
}

/// Saída padronizada no terminal (stdout para dados, stderr para erros).
enum Output {
    static func info(_ message: String) {
        print(message)
    }

    static func step(_ message: String) {
        print("• \(message)")
    }

    static func ok(_ message: String) {
        print("✓ \(message)")
    }

    static func warn(_ message: String) {
        print("! \(message)")
    }

    static func error(_ message: String) {
        FileHandle.standardError.write(Data("erro: \(message)\n".utf8))
    }
}

/// Parser mínimo de argumentos: aceita `--chave valor`, `--chave=valor` e `--flag`.
struct Arguments {
    let command: String?
    private var values: [String: String] = [:]
    private var flags: Set<String> = []

    init(_ raw: [String]) {
        self.command = raw.first
        var index = 1
        while index < raw.count {
            let token = raw[index]
            if token.hasPrefix("--") {
                let body = String(token.dropFirst(2))
                if let equalsIndex = body.firstIndex(of: "=") {
                    let key = String(body[..<equalsIndex])
                    let value = String(body[body.index(after: equalsIndex)...])
                    values[key] = value
                } else if index + 1 < raw.count, !raw[index + 1].hasPrefix("--") {
                    values[body] = raw[index + 1]
                    index += 1
                } else {
                    flags.insert(body)
                }
            }
            index += 1
        }
    }

    func string(_ key: String) -> String? {
        values[key]
    }

    func int(_ key: String) -> Int? {
        values[key].flatMap(Int.init)
    }

    func double(_ key: String) -> Double? {
        values[key].flatMap(Double.init)
    }

    func has(_ key: String) -> Bool {
        flags.contains(key) || values[key] != nil
    }

    func requireString(_ key: String) throws -> String {
        guard let value = values[key], !value.isEmpty else {
            throw SpikeError("missing required argument --\(key)")
        }
        return value
    }

    func requireInt(_ key: String) throws -> Int {
        guard let raw = values[key], let value = Int(raw) else {
            throw SpikeError("missing or invalid integer argument --\(key)")
        }
        return value
    }
}

/// Verifica a permissão de gravação de tela (TCC do macOS).
enum ScreenPermission {
    static func isGranted() -> Bool {
        CGPreflightScreenCaptureAccess()
    }

    /// Dispara o diálogo do sistema na primeira vez; depois disso o usuário
    /// precisa habilitar manualmente em Ajustes do Sistema.
    @discardableResult
    static func request() -> Bool {
        CGRequestScreenCaptureAccess()
    }

    /// Explica o estado atual e o que fazer quando a permissão não foi concedida.
    static func explainIfMissing() -> Bool {
        if isGranted() {
            return true
        }
        _ = request()
        Output.warn("screen recording permission not granted yet")
        Output.info(
            """
            Abra Ajustes do Sistema → Privacidade e Segurança → Gravação de Tela,
            habilite o Terminal (ou o app que está rodando o binário) e execute
            o comando novamente. Sem essa permissão o ScreenCaptureKit não retorna janelas.
            """
        )
        return false
    }
}

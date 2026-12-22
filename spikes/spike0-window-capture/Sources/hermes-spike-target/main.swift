import AppKit
import CoreGraphics
import Foundation
import QuartzCore

/// App alvo controlado do Spike 0.
///
/// Abre uma ou mais janelas com conteúdo animado e, ao receber o gatilho
/// (arquivo `--trigger`), apresenta em sequência menu suspenso, sheet, diálogo
/// modal, popover e menu de contexto — sem depender de Acessibilidade/cliques
/// — para o `record` provar o que entra (ou não) na captura isolada de janela
/// (Risco A). As mesmas janelas servem ao `multi` (Risco B).

/// Janela do alvo que permite sair totalmente da tela: o `NSWindow` padrão
/// reposiciona a janela para manter uma faixa visível (`constrainFrameRect`),
/// o que impediria testar ocultação real por coordenadas negativas.
final class FreePositionWindow: NSWindow {
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect {
        frameRect
    }
}

final class TargetContentView: NSView {
    let index: Int
    let tint: NSColor
    var phaseName = "aguardando gatilho"
    var tick = 0

    init(index: Int, frame: NSRect) {
        self.index = index
        // Carmim (#F43F5E) para a janela 1, azul-info (#38BDF8) para a 2.
        self.tint = index % 2 == 0
            ? NSColor(srgbRed: 0.957, green: 0.247, blue: 0.369, alpha: 1)
            : NSColor(srgbRed: 0.220, green: 0.741, blue: 0.973, alpha: 1)
        super.init(frame: frame)
        wantsLayer = true
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) não é usado no alvo do Spike 0")
    }

    override var isOpaque: Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        // Fundo cosmos escuro (#070B14)
        NSColor(srgbRed: 0.027, green: 0.043, blue: 0.078, alpha: 1).setFill()
        bounds.fill()

        // Faixa superior na cor do alvo: distingue as janelas na revisão dos quadros.
        tint.setFill()
        NSRect(x: 0, y: bounds.height - 16, width: bounds.width, height: 16).fill()

        // Bloco animado: muda de posição a ~30 fps, provando que o fluxo está vivo.
        let cycle = 120
        let progress = CGFloat(tick % cycle) / CGFloat(cycle - 1)
        let blockWidth = max(60, bounds.width * 0.22)
        let blockX = (bounds.width - blockWidth) * progress
        tint.withAlphaComponent(0.9).setFill()
        NSRect(x: blockX, y: 28, width: blockWidth, height: 22).fill()

        drawText("Hermes Spike Target \(index + 1)", at: NSPoint(x: 28, y: bounds.height - 86), size: 30, weight: .bold, color: .white)
        drawText(
            "Janela controlada do Spike 0 — Risco A (popups) / Risco B (multi-janela)",
            at: NSPoint(x: 28, y: bounds.height - 114), size: 15, weight: .regular, color: NSColor(white: 0.8, alpha: 1)
        )
        drawText(
            "fase: \(phaseName)   tick: \(tick)",
            at: NSPoint(x: 28, y: bounds.height - 142), size: 13, weight: .regular, color: tint, monospaced: true
        )
        drawText(
            "NSWindow.windowNumber = \(window?.windowNumber ?? 0)",
            at: NSPoint(x: 28, y: 64), size: 12, weight: .regular, color: NSColor(white: 0.65, alpha: 1), monospaced: true
        )
    }

    private func drawText(_ text: String, at point: NSPoint, size: CGFloat, weight: NSFont.Weight, color: NSColor, monospaced: Bool = false) {
        let font = monospaced
            ? NSFont.monospacedSystemFont(ofSize: size, weight: weight)
            : NSFont.systemFont(ofSize: size, weight: weight)
        (text as NSString).draw(
            at: point,
            withAttributes: [.font: font, .foregroundColor: color]
        )
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private struct TargetWindow {
        let window: NSWindow
        let contentView: TargetContentView
    }

    private var targets: [TargetWindow] = []
    private var windowCount = 1
    private var triggerPath: String?
    private var statusPath: String?
    private var logPath: String?
    private var animate = true
    private var onlyPhase: String?
    private var hideMode: String?
    private var layout = "side"
    private var originalCursorLocation: CGPoint?

    private var triggerDate: Date?
    private var animationTimer: Timer?
    private var triggerPollTimer: Timer?
    private var activeMenu: NSMenu?
    private var activeSheet: NSWindow?
    private var activePopover: NSPopover?
    private var activeAlert: NSAlert?
    private var events: [[String: Any]] = []
    private var sequenceStarted = false

    init(arguments: [String]) {
        super.init()
        var index = 0
        while index < arguments.count {
            let argument = arguments[index]
            switch argument {
            case "--windows":
                if index + 1 < arguments.count, let value = Int(arguments[index + 1]) {
                    windowCount = max(1, value)
                    index += 1
                }
            case "--trigger":
                if index + 1 < arguments.count {
                    triggerPath = arguments[index + 1]
                    index += 1
                }
            case "--status":
                if index + 1 < arguments.count {
                    statusPath = arguments[index + 1]
                    index += 1
                }
            case "--log":
                if index + 1 < arguments.count {
                    logPath = arguments[index + 1]
                    index += 1
                }
            case "--no-animate":
                animate = false
            case "--only":
                if index + 1 < arguments.count {
                    onlyPhase = arguments[index + 1]
                    index += 1
                }
            case "--hide-mode":
                if index + 1 < arguments.count {
                    hideMode = arguments[index + 1]
                    index += 1
                }
            case "--layout":
                if index + 1 < arguments.count {
                    layout = arguments[index + 1]
                    index += 1
                }
            default:
                break
            }
            index += 1
        }
    }

    // MARK: - Ciclo de vida

    func applicationDidFinishLaunching(_ notification: Notification) {
        buildMainMenu()

        for index in 0..<windowCount {
            // Lado a lado para o Risco B; `--layout overlap` empilha todas na
            // mesma posição para medir se janela totalmente coberta continua
            // recebendo quadros.
            let x = layout == "overlap" ? 80 : 80 + CGFloat(index) * 720
            let frame = NSRect(x: x, y: 280, width: 700, height: 440)
            let window = FreePositionWindow(
                contentRect: frame,
                styleMask: [.titled, .closable, .miniaturizable, .resizable],
                backing: .buffered,
                defer: false
            )
            window.title = "Hermes Spike Target \(index + 1)"
            window.isReleasedWhenClosed = false
            let content = TargetContentView(index: index, frame: NSRect(x: 0, y: 0, width: frame.width, height: frame.height))
            content.autoresizingMask = [.width, .height]
            content.toolTip = "Tooltip de teste — Risco A (janela flutuante)"
            window.contentView = content
            window.makeKeyAndOrderFront(nil)
            window.orderFrontRegardless()
            targets.append(TargetWindow(window: window, contentView: content))
        }

        NSApp.activate(ignoringOtherApps: true)
        recordEvent("ready")

        if layout == "overlap" {
            let timer = Timer(timeInterval: 2.0, repeats: false) { [weak self] _ in
                guard let self else { return }
                for (index, target) in self.targets.enumerated() {
                    let visible = target.window.occlusionState.contains(.visible)
                    self.writeLog("overlap window \(index + 1) number=\(target.window.windowNumber) occlusionVisible=\(visible)")
                }
            }
            RunLoop.main.add(timer, forMode: .common)
        }

        if animate {
            startAnimation()
        }
        if let triggerPath {
            let timer = Timer(timeInterval: 0.05, repeats: true) { [weak self] timer in
                guard let self else {
                    timer.invalidate()
                    return
                }
                if FileManager.default.fileExists(atPath: triggerPath) {
                    timer.invalidate()
                    self.startSequence(reason: "arquivo de gatilho")
                }
            }
            triggerPollTimer = timer
            RunLoop.main.add(timer, forMode: .common)
        } else {
            let timer = Timer(timeInterval: 1.2, repeats: false) { [weak self] _ in
                self?.startSequence(reason: "automático")
            }
            RunLoop.main.add(timer, forMode: .common)
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        animationTimer?.invalidate()
        triggerPollTimer?.invalidate()
        if originalCursorLocation != nil {
            restoreCursor()
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }

    // MARK: - Sequência do Risco A

    private func startSequence(reason: String) {
        guard !sequenceStarted else { return }
        sequenceStarted = true
        triggerDate = Date()
        recordEvent("trigger:\(reason)")

        // Modo isolado (`--only popover|alert|tooltip`): testa um elemento por vez,
        // sem interferência de modal/alerta de outras fases.
        if let onlyPhase {
            runOnlyPhase(onlyPhase)
            return
        }

        // Modo de ocultação: a janela some da tela 2s após o gatilho, mas o
        // conteúdo continua animando — mede se a captura por janela sobrevive.
        if let hideMode {
            schedule(at: 2.0, name: "hide-\(hideMode)", snapshot: false) { [weak self] in
                self?.applyHideMode(hideMode)
            }
            schedule(at: 5.0, name: "done", snapshot: false) { [weak self] in
                self?.setPhase("modo \(hideMode) concluído")
            }
            return
        }

        // 0.5s — menu suspenso (bloqueia em popUp até cancelTracking em 3.0s)
        schedule(at: 0.5, name: "menu-open") { [weak self] in self?.presentDropdownMenu() }
        schedule(at: 3.0, name: "menu-close", snapshot: false) { [weak self] in
            self?.activeMenu?.cancelTracking()
            self?.activeMenu = nil
            self?.setPhase("menu suspenso fechado")
        }

        // 3.6s — sheet anexado à janela principal, fechado em 6.1s
        schedule(at: 3.6, name: "sheet-open") { [weak self] in self?.presentSheet() }
        schedule(at: 6.1, name: "sheet-close", snapshot: false) { [weak self] in self?.dismissSheet() }

        // 6.8s — diálogo modal (NSAlert.runModal), abortado em 9.3s
        schedule(at: 6.8, name: "alert-open") { [weak self] in self?.presentModalAlert() }
        schedule(at: 9.3, name: "alert-close", snapshot: false) { [weak self] in
            self?.activeAlert?.window.orderOut(nil)
            NSApp.abortModal()
            self?.activeAlert = nil
            self?.setPhase("diálogo modal fechado")
        }

        // 10.0s — popover (janela flutuante), fechado em 12.5s
        schedule(at: 10.0, name: "popover-open") { [weak self] in self?.presentPopover() }
        schedule(at: 12.5, name: "popover-close", snapshot: false) { [weak self] in
            self?.activePopover?.close()
            self?.activePopover = nil
            self?.setPhase("popover fechado")
        }

        // 13.2s — menu de contexto programático, fechado em 15.7s
        schedule(at: 13.2, name: "context-menu-open") { [weak self] in self?.presentContextMenu() }
        schedule(at: 15.7, name: "context-menu-close", snapshot: false) { [weak self] in
            self?.activeMenu?.cancelTracking()
            self?.activeMenu = nil
            self?.setPhase("menu de contexto fechado")
        }

        schedule(at: 16.2, name: "done", snapshot: false) { [weak self] in
            self?.setPhase("sequência concluída — janela segue aberta")
        }
    }

    private func applyHideMode(_ mode: String) {
        guard let target = targets.first else { return }
        setPhase("modo oculto: \(mode)")
        switch mode {
        case "offscreen":
            let frame = target.window.frame
            target.window.setFrameOrigin(NSPoint(x: -frame.width - 500, y: frame.origin.y))
        case "orderout":
            target.window.orderOut(nil)
        case "miniaturize":
            target.window.miniaturize(nil)
        case "alpha0":
            target.window.alphaValue = 0
        default:
            writeLog("hide mode desconhecido: \(mode)")
        }
        let visible = target.window.occlusionState.contains(.visible)
        writeLog("hide applied: \(mode) isVisible=\(target.window.isVisible) occlusionVisible=\(visible) frame=\(target.window.frame)")
        for (delay, name) in [(0.6, "hidden-0.6s"), (1.6, "hidden-1.6s"), (2.6, "hidden-2.6s")] {
            let timer = Timer(timeInterval: delay, repeats: false) { [weak self] _ in
                self?.recordEvent("\(mode)-\(name)")
            }
            RunLoop.main.add(timer, forMode: .common)
        }
    }

    private func runOnlyPhase(_ phase: String) {
        switch phase {
        case "popover":
            schedule(at: 0.5, name: "popover-open") { [weak self] in self?.presentPopover() }
            schedule(at: 5.0, name: "popover-close", snapshot: false) { [weak self] in
                self?.activePopover?.close()
                self?.activePopover = nil
                self?.setPhase("popover fechado")
            }
            schedule(at: 5.5, name: "done", snapshot: false) { [weak self] in
                self?.setPhase("sequência concluída — janela segue aberta")
            }
        case "alert":
            schedule(at: 0.5, name: "alert-open") { [weak self] in self?.presentModalAlert() }
            // 5s aberto: tempo suficiente para o watcher detectar e iniciar a
            // captura do display + recorte antes de o alerta fechar.
            schedule(at: 5.0, name: "alert-close", snapshot: false) { [weak self] in
                self?.activeAlert?.window.orderOut(nil)
                NSApp.abortModal()
                self?.activeAlert = nil
                self?.setPhase("diálogo modal fechado")
            }
            schedule(at: 5.5, name: "done", snapshot: false) { [weak self] in
                self?.setPhase("sequência concluída — janela segue aberta")
            }
        case "tooltip":
            schedule(at: 0.5, name: "tooltip-hover", snapshot: false) { [weak self] in self?.hoverForToolTip() }
            schedule(at: 5.0, name: "tooltip-leave", snapshot: false) { [weak self] in self?.restoreCursor() }
            schedule(at: 5.5, name: "done", snapshot: false) { [weak self] in
                self?.setPhase("sequência concluída — janela segue aberta")
            }
        default:
            writeLog("only phase desconhecida: \(phase)")
        }
    }

    private func hoverForToolTip() {
        guard let target = targets.first else { return }
        setPhase("tooltip: cursor sobre a janela")
        originalCursorLocation = CGEvent(source: nil)?.location
        let appKitPoint = NSPoint(x: target.window.frame.midX, y: target.window.frame.midY)
        let primaryHeight = NSScreen.screens.first?.frame.height ?? 0
        let cgPoint = CGPoint(x: appKitPoint.x, y: primaryHeight - appKitPoint.y)
        CGWarpMouseCursorPosition(cgPoint)
        CGAssociateMouseAndMouseCursorPosition(1)
        writeLog("tooltip cursor warp to \(Int(cgPoint.x)),\(Int(cgPoint.y))")
        for (delay, name) in [(1.2, "tooltip-1.2s"), (2.2, "tooltip-2.2s"), (3.5, "tooltip-3.5s")] {
            let timer = Timer(timeInterval: delay, repeats: false) { [weak self] _ in
                self?.recordEvent(name)
            }
            RunLoop.main.add(timer, forMode: .common)
        }
    }

    private func restoreCursor() {
        if let originalCursorLocation {
            CGWarpMouseCursorPosition(originalCursorLocation)
            CGAssociateMouseAndMouseCursorPosition(1)
        }
        setPhase("tooltip: cursor restaurado")
    }

    private func presentDropdownMenu() {
        guard let target = targets.first else { return }
        NSApp.activate(ignoringOtherApps: true)
        setPhase("menu suspenso aberto")
        let menu = NSMenu(title: "Menu de teste")
        for (index, title) in ["Abrir no PC", "Minimizar no Mac", "Fechar janela", "Sessão separada"].enumerated() {
            menu.addItem(NSMenuItem(title: title, action: nil, keyEquivalent: index == 0 ? "o" : ""))
        }
        activeMenu = menu
        let point = NSPoint(x: 110, y: target.contentView.bounds.height - 150)
        // Bloqueia até `menu-close` chamar cancelTracking().
        menu.popUp(positioning: nil, at: point, in: target.contentView)
    }

    private func presentSheet() {
        guard let parent = targets.first?.window else { return }
        NSApp.activate(ignoringOtherApps: true)
        setPhase("sheet anexado")
        let sheet = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 480, height: 190),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        sheet.title = "Hermes Sheet de Teste"
        let content = makeDarkContentView(size: NSSize(width: 480, height: 190))
        content.addSubview(makeLabel("Sheet anexado à janela principal", frame: NSRect(x: 22, y: 126, width: 430, height: 28), size: 19, weight: .semibold, color: .white))
        content.addSubview(makeLabel("Risco A: sheet é uma janela separada da janela principal.", frame: NSRect(x: 22, y: 94, width: 430, height: 20), size: 13, weight: .regular, color: NSColor(white: 0.78, alpha: 1)))
        content.addSubview(makeLabel("NSWindow.windowNumber = \(sheet.windowNumber)", frame: NSRect(x: 22, y: 58, width: 430, height: 20), size: 12, weight: .regular, color: NSColor(white: 0.6, alpha: 1)))
        sheet.contentView = content
        activeSheet = sheet
        parent.beginSheet(sheet, completionHandler: nil)
        writeLog("sheet windowNumber=\(sheet.windowNumber)")
    }

    private func dismissSheet() {
        if let sheet = activeSheet, let parent = targets.first?.window {
            parent.endSheet(sheet)
            sheet.orderOut(nil)
        }
        activeSheet = nil
        setPhase("sheet fechado")
    }

    private func presentModalAlert() {
        NSApp.activate(ignoringOtherApps: true)
        setPhase("diálogo modal aberto")
        let alert = NSAlert()
        alert.messageText = "Diálogo de teste — Risco A"
        alert.informativeText = "Janela separada da janela principal; o `record` deve mostrar se ele entra ou não no vídeo."
        alert.alertStyle = .informational
        alert.addButton(withTitle: "OK")
        activeAlert = alert
        let response = alert.runModal()
        writeLog("alert returned response=\(response.rawValue)")
    }

    private func presentPopover() {
        guard let target = targets.first else { return }
        NSApp.activate(ignoringOtherApps: true)
        setPhase("popover aberto")
        let popover = NSPopover()
        popover.behavior = .applicationDefined
        let controller = NSViewController()
        let view = makeDarkContentView(size: NSSize(width: 330, height: 120))
        view.addSubview(makeLabel("Popover de teste — Risco A", frame: NSRect(x: 18, y: 68, width: 294, height: 26), size: 17, weight: .semibold, color: .white))
        view.addSubview(makeLabel("Janela flutuante separada da janela principal.", frame: NSRect(x: 18, y: 38, width: 294, height: 20), size: 12, weight: .regular, color: NSColor(white: 0.78, alpha: 1)))
        controller.view = view
        popover.contentViewController = controller
        activePopover = popover
        let anchor = NSRect(x: target.contentView.bounds.midX - 10, y: 78, width: 20, height: 20)
        popover.show(relativeTo: anchor, of: target.contentView, preferredEdge: .maxY)
        writeLog("popover windowNumber=\(popover.contentViewController?.view.window?.windowNumber ?? 0)")
    }

    private func presentContextMenu() {
        guard let target = targets.first else { return }
        NSApp.activate(ignoringOtherApps: true)
        setPhase("menu de contexto aberto")
        let menu = NSMenu(title: "Menu de contexto")
        for title in ["Copiar", "Colar", "Fixar no topo", "Fechar janela"] {
            menu.addItem(NSMenuItem(title: title, action: nil, keyEquivalent: ""))
        }
        activeMenu = menu
        let locationInView = NSPoint(x: target.contentView.bounds.midX, y: target.contentView.bounds.midY)
        let locationInWindow = target.contentView.convert(locationInView, to: nil)
        if let event = NSEvent.mouseEvent(
            with: .rightMouseDown,
            location: locationInWindow,
            modifierFlags: [],
            timestamp: ProcessInfo.processInfo.systemUptime,
            windowNumber: target.window.windowNumber,
            context: nil,
            eventNumber: 0,
            clickCount: 1,
            pressure: 1
        ) {
            NSMenu.popUpContextMenu(menu, with: event, for: target.contentView)
        } else {
            menu.popUp(positioning: nil, at: NSPoint(x: 90, y: 90), in: target.contentView)
        }
    }

    // MARK: - Apoio

    private func buildMainMenu() {
        let menuBar = NSMenu()
        let appMenuItem = NSMenuItem()
        menuBar.addItem(appMenuItem)
        let appMenu = NSMenu()
        appMenu.addItem(NSMenuItem(title: "Sair do Hermes Spike Target", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        appMenuItem.submenu = appMenu
        NSApp.mainMenu = menuBar
    }

    private func startAnimation() {
        let timer = Timer(timeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            guard let self else { return }
            for target in self.targets {
                target.contentView.tick += 1
                target.contentView.needsDisplay = true
            }
        }
        animationTimer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    private func setPhase(_ name: String) {
        for target in targets {
            target.contentView.phaseName = name
            target.contentView.needsDisplay = true
        }
        writeLog("phase \(name)")
    }

    private func makeDarkContentView(size: NSSize) -> NSView {
        let view = NSView(frame: NSRect(origin: .zero, size: size))
        view.wantsLayer = true
        view.layer?.backgroundColor = NSColor(srgbRed: 0.047, green: 0.071, blue: 0.129, alpha: 1).cgColor
        return view
    }

    private func makeLabel(_ text: String, frame: NSRect, size: CGFloat, weight: NSFont.Weight, color: NSColor) -> NSTextField {
        let label = NSTextField(labelWithString: text)
        label.frame = frame
        label.font = NSFont.systemFont(ofSize: size, weight: weight)
        label.textColor = color
        label.backgroundColor = .clear
        label.isBezeled = false
        label.isEditable = false
        label.isSelectable = false
        return label
    }

    /// Agenda uma ação no run loop comum (dispara também durante tracking de
    /// menu e modal) e registra um snapshot das janelas 0.4s depois.
    private func schedule(at delay: Double, name: String, snapshot: Bool = true, action: @escaping () -> Void) {
        let timer = Timer(timeInterval: delay, repeats: false) { [weak self] _ in
            guard let self else { return }
            self.recordEvent(name)
            if snapshot {
                let snapshotTimer = Timer(timeInterval: 0.4, repeats: false) { [weak self] _ in
                    self?.recordEvent("\(name)-snapshot")
                }
                RunLoop.main.add(snapshotTimer, forMode: .common)
            }
            action()
        }
        RunLoop.main.add(timer, forMode: .common)
    }

    private func ownOnScreenWindows() -> [[String: Any]] {
        let pid = Int(getpid())
        guard let infoList = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] else {
            return []
        }
        return infoList.compactMap { item in
            guard
                let ownerPID = item[kCGWindowOwnerPID as String] as? Int, ownerPID == pid,
                let number = item[kCGWindowNumber as String] as? Int,
                let layer = item[kCGWindowLayer as String] as? Int,
                let bounds = item[kCGWindowBounds as String] as? [String: Any]
            else {
                return nil
            }
            return [
                "number": number,
                "layer": layer,
                "x": bounds["X"] ?? 0,
                "y": bounds["Y"] ?? 0,
                "width": bounds["Width"] ?? 0,
                "height": bounds["Height"] ?? 0,
            ]
        }
    }

    private func recordEvent(_ name: String) {
        let now = Date()
        let relative = triggerDate.map { now.timeIntervalSince($0) } ?? 0
        let ownWindows = ownOnScreenWindows()
        let event: [String: Any] = [
            "name": name,
            "epoch": now.timeIntervalSince1970,
            "relative": relative,
            "ownWindows": ownWindows,
        ]
        events.append(event)
        let windowSummary = ownWindows
            .map { "\($0["number"] ?? "?"):L\($0["layer"] ?? "?")" }
            .joined(separator: ",")
        writeLog(String(format: "event %@ +%.2fs epoch=%.3f windows=%@", name, relative, now.timeIntervalSince1970, windowSummary))
        writeStatus()
    }

    private func writeLog(_ line: String) {
        let stamp = String(format: "%.3f", Date().timeIntervalSince1970)
        let text = "\(stamp) \(line)\n"
        FileHandle.standardOutput.write(Data(text.utf8))
        guard let logPath else { return }
        let url = URL(fileURLWithPath: logPath)
        if let handle = try? FileHandle(forWritingTo: url) {
            _ = try? handle.seekToEnd()
            try? handle.write(contentsOf: Data(text.utf8))
            try? handle.close()
        } else {
            try? text.write(to: url, atomically: true, encoding: .utf8)
        }
    }

    private func writeStatus() {
        guard let statusPath else { return }
        let payload: [String: Any] = [
            "pid": Int(getpid()),
            "windows": targets.map { target -> [String: Any] in
                [
                    "index": target.contentView.index,
                    "number": target.window.windowNumber,
                    "title": target.window.title,
                    "frame": [
                        "x": target.window.frame.origin.x,
                        "y": target.window.frame.origin.y,
                        "width": target.window.frame.width,
                        "height": target.window.frame.height,
                    ],
                ]
            },
            "triggerAt": triggerDate.map { $0.timeIntervalSince1970 as Any } ?? NSNull(),
            "events": events,
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: payload, options: [.prettyPrinted, .sortedKeys]) else {
            return
        }
        try? data.write(to: URL(fileURLWithPath: statusPath), options: .atomic)
    }
}

let application = NSApplication.shared
let appDelegate = AppDelegate(arguments: Array(CommandLine.arguments.dropFirst()))
application.delegate = appDelegate
application.setActivationPolicy(.regular)
application.run()

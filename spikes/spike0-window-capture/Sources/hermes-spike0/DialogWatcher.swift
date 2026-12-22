import AppKit
import AVFoundation
import Carbon
import CoreGraphics
import CoreImage
import CoreMedia
import CoreVideo
import Foundation
import ImageIO
import ScreenCaptureKit
import UniformTypeIdentifiers
import Darwin

/// Janela candidata a diálogo modal/sistema detectada pelo CGWindowList.
struct DialogWindow {
    let id: CGWindowID
    let pid: Int32
    let owner: String
    let title: String
    let layer: Int
    let bounds: CGRect
    let kind: String

    var key: String { "\(kind)-\(id)" }
}

/// Detecção de diálogos fora da janela principal:
/// - `system`: janelas de agentes de autenticação/segurança do macOS (lista de
///   owners conhecidos; validar conforme a versão do macOS);
/// - `app-modal`: janela extra do mesmo PID da sessão, em camada de diálogo
///   (ex.: `NSAlert`, layer 8), excluindo a janela principal e menus (layer 101).
enum DialogDetector {
    static let systemOwners: Set<String> = [
        "securityagent",
        "authorizationhost",
        "coreauthui",
        "coreservicesuiagent",
        "usernotificationcenter",
        "systemuiserver",
        "loginwindow",
    ]

    static func candidates(
        sessionPID: Int32?,
        mainWindowID: CGWindowID?,
        extraSystemOwners: Set<String> = []
    ) -> [DialogWindow] {
        let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
        guard let raw = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] else {
            return []
        }
        var result: [DialogWindow] = []
        for info in raw {
            let number = (info[kCGWindowNumber as String] as? CGWindowID) ?? 0
            guard number != 0 else { continue }
            let layer = (info[kCGWindowLayer as String] as? Int) ?? 0
            let owner = (info[kCGWindowOwnerName as String] as? String) ?? ""
            let ownerLower = owner.lowercased()
            let ownerPID = (info[kCGWindowOwnerPID as String] as? Int32) ?? 0
            let title = (info[kCGWindowName as String] as? String) ?? ""
            let alpha = (info[kCGWindowAlpha as String] as? Double) ?? 1
            guard alpha > 0.05 else { continue }
            guard let boundsDict = info[kCGWindowBounds as String] as? NSDictionary,
                  let bounds = CGRect(dictionaryRepresentation: boundsDict as CFDictionary)
            else { continue }
            // Ignora barras e janelas minúsculas (ex.: helpers de 66x20 pt).
            guard bounds.width >= 160, bounds.height >= 80 else { continue }

            let isSystem = systemOwners.contains(ownerLower)
                || extraSystemOwners.contains(ownerLower)
                || systemOwners.contains(where: { ownerLower.contains($0) })
            if isSystem {
                result.append(
                    DialogWindow(id: number, pid: ownerPID, owner: owner, title: title, layer: layer, bounds: bounds, kind: "system")
                )
                continue
            }
            if let sessionPID, ownerPID == sessionPID, number != mainWindowID {
                // Camadas 1..99: diálogos/modais do app. Exclui menus (101) e
                // janelas normais (0, geralmente a principal ou sheets já
                // capturados junto da janela principal).
                if layer > 0 && layer < 100 {
                    result.append(
                        DialogWindow(id: number, pid: ownerPID, owner: owner, title: title, layer: layer, bounds: bounds, kind: "app-modal")
                    )
                }
            }
        }
        // Prioridade: agentes de autenticação primeiro; depois os demais
        // diálogos do sistema; por último os modais do app. A camada maior
        // tende a ser o diálogo mais ao topo; o id desempata.
        return result.sorted { lhs, rhs in
            let leftRank = rank(of: lhs)
            let rightRank = rank(of: rhs)
            if leftRank != rightRank { return leftRank < rightRank }
            if lhs.layer != rhs.layer { return lhs.layer > rhs.layer }
            return lhs.id < rhs.id
        }
    }

    /// Agentes que pedem senha/autenticação do sistema.
    private static let authOwners: Set<String> = [
        "securityagent",
        "authorizationhost",
        "coreauthui",
    ]

    private static func rank(of dialog: DialogWindow) -> Int {
        let ownerLower = dialog.owner.lowercased()
        if authOwners.contains(where: { ownerLower.contains($0) }) {
            return 0
        }
        return dialog.kind == "system" ? 1 : 2
    }

    /// Todas as janelas on-screen úteis para diagnóstico (`--debug`).
    static func debugWindows() -> [(id: CGWindowID, owner: String, title: String, layer: Int, bounds: CGRect)] {
        let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
        guard let raw = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] else {
            return []
        }
        return raw.compactMap { info in
            guard let id = info[kCGWindowNumber as String] as? CGWindowID,
                  let boundsDict = info[kCGWindowBounds as String] as? NSDictionary,
                  let bounds = CGRect(dictionaryRepresentation: boundsDict as CFDictionary),
                  bounds.width >= 120, bounds.height >= 60
            else { return nil }
            return (
                id: id,
                owner: (info[kCGWindowOwnerName as String] as? String) ?? "",
                title: (info[kCGWindowName as String] as? String) ?? "",
                layer: (info[kCGWindowLayer as String] as? Int) ?? 0,
                bounds: bounds
            )
        }
    }
}

/// Grava o recorte do diálogo: recebe quadros do display inteiro, recorta o
/// retângulo do diálogo em pixels nativos ANTES do encoder e grava um `.mov`
/// só com o recorte. O cliente nunca recebe a tela inteira.
final class DialogRecorder: NSObject, SCStreamOutput, SCStreamDelegate {
    let queue = DispatchQueue(label: "hermes.spike0.dialog-recorder", qos: .userInitiated)

    let dialog: DialogWindow
    let display: SCDisplay
    let cropPixelRect: CGRect
    let outputURL: URL
    let pngURL: URL

    let width: Int
    let height: Int
    private var writer: AVAssetWriter?
    private var input: AVAssetWriterInput?
    private var adaptor: AVAssetWriterInputPixelBufferAdaptor?
    private var sessionStarted = false
    private var finishing = false
    private var pngWritten = false

    private(set) var appendedFrames = 0
    private(set) var droppedFrames = 0
    private(set) var skippedFrames = 0
    private(set) var streamError: String?
    private(set) var finishError: String?

    init(dialog: DialogWindow, display: SCDisplay, cropPixelRect: CGRect, outputURL: URL, pngURL: URL) throws {
        self.dialog = dialog
        self.display = display
        self.cropPixelRect = cropPixelRect
        self.outputURL = outputURL
        self.pngURL = pngURL
        self.width = max(2, Int(cropPixelRect.width.rounded(.down)) & ~1)
        self.height = max(2, Int(cropPixelRect.height.rounded(.down)) & ~1)
        super.init()
        try prepareWriter()
    }

    private func prepareWriter() throws {
        let fileManager = FileManager.default
        try fileManager.createDirectory(at: outputURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        if fileManager.fileExists(atPath: outputURL.path) {
            try fileManager.removeItem(at: outputURL)
        }
        if fileManager.fileExists(atPath: pngURL.path) {
            try fileManager.removeItem(at: pngURL)
        }

        let writer = try AVAssetWriter(outputURL: outputURL, fileType: .mov)
        let bitrate = max(6_000_000, min(30_000_000, width * height * 6))
        let videoSettings: [String: Any] = [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: width,
            AVVideoHeightKey: height,
            AVVideoCompressionPropertiesKey: [
                AVVideoAverageBitRateKey: bitrate,
                AVVideoMaxKeyFrameIntervalKey: 30,
            ],
        ]
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: videoSettings)
        input.expectsMediaDataInRealTime = true

        let sourceAttributes: [String: Any] = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: width,
            kCVPixelBufferHeightKey as String: height,
        ]
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(
            assetWriterInput: input,
            sourcePixelBufferAttributes: sourceAttributes
        )
        guard writer.canAdd(input) else {
            throw SpikeError("AVAssetWriter rejected dialog video input")
        }
        writer.add(input)
        guard writer.startWriting() else {
            throw SpikeError("AVAssetWriter failed to start dialog writing: \(writer.error?.localizedDescription ?? "unknown error")")
        }
        self.writer = writer
        self.input = input
        self.adaptor = adaptor
    }

    func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer, of outputType: SCStreamOutputType) {
        guard outputType == .screen, !finishing else { return }
        guard let writer, let input, let adaptor else { return }
        guard
            let attachmentsArray = CMSampleBufferGetSampleAttachmentsArray(sampleBuffer, createIfNecessary: false) as? [[SCStreamFrameInfo: Any]],
            let attachments = attachmentsArray.first,
            let rawStatus = attachments[SCStreamFrameInfo.status] as? Int,
            let status = SCFrameStatus(rawValue: rawStatus),
            status == .complete
        else {
            skippedFrames += 1
            return
        }
        guard let imageBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else {
            skippedFrames += 1
            return
        }
        guard let cropped = Self.crop(pixelBuffer: imageBuffer, to: CGRect(x: 0, y: 0, width: width, height: height), origin: cropPixelRect.origin) else {
            skippedFrames += 1
            return
        }
        let presentationTime = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)
        if !sessionStarted {
            writer.startSession(atSourceTime: presentationTime)
            sessionStarted = true
        }
        guard input.isReadyForMoreMediaData else {
            droppedFrames += 1
            return
        }
        if adaptor.append(cropped, withPresentationTime: presentationTime) {
            appendedFrames += 1
            if !pngWritten {
                pngWritten = true
                Self.writePNG(pixelBuffer: cropped, to: pngURL)
            }
        } else {
            droppedFrames += 1
            if finishError == nil {
                finishError = writer.error?.localizedDescription ?? "pixel buffer append failed"
            }
        }
    }

    func stream(_ stream: SCStream, didStopWithError error: Error) {
        queue.async { [weak self] in
            self?.streamError = error.localizedDescription
        }
    }

    func finish() async {
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            queue.async {
                guard !self.finishing else {
                    continuation.resume()
                    return
                }
                self.finishing = true
                self.input?.markAsFinished()
                guard let writer = self.writer, self.sessionStarted else {
                    self.writer?.cancelWriting()
                    continuation.resume()
                    return
                }
                writer.finishWriting {
                    if self.finishError == nil {
                        self.finishError = writer.error?.localizedDescription
                    }
                    continuation.resume()
                }
            }
        }
    }

    /// Recorta um retângulo do pixel buffer de origem (BGRA) para um novo buffer.
    private static func crop(pixelBuffer source: CVPixelBuffer, to rect: CGRect, origin: CGPoint) -> CVPixelBuffer? {
        let width = Int(rect.width)
        let height = Int(rect.height)
        let x = Int(origin.x)
        let y = Int(origin.y)
        guard width >= 2, height >= 2 else { return nil }

        CVPixelBufferLockBaseAddress(source, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(source, .readOnly) }
        guard let srcBase = CVPixelBufferGetBaseAddress(source) else { return nil }
        let srcBPR = CVPixelBufferGetBytesPerRow(source)
        let srcW = CVPixelBufferGetWidth(source)
        let srcH = CVPixelBufferGetHeight(source)
        guard x >= 0, y >= 0, x + width <= srcW, y + height <= srcH else { return nil }

        var destination: CVPixelBuffer?
        let attributes: [CFString: Any] = [
            kCVPixelBufferCGImageCompatibilityKey: true,
            kCVPixelBufferCGBitmapContextCompatibilityKey: true,
            kCVPixelBufferIOSurfacePropertiesKey: [:] as CFDictionary,
        ]
        guard CVPixelBufferCreate(
            kCFAllocatorDefault, width, height, kCVPixelFormatType_32BGRA,
            attributes as CFDictionary, &destination
        ) == kCVReturnSuccess, let destination else { return nil }

        CVPixelBufferLockBaseAddress(destination, [])
        defer { CVPixelBufferUnlockBaseAddress(destination, []) }
        guard let dstBase = CVPixelBufferGetBaseAddress(destination) else { return nil }
        let dstBPR = CVPixelBufferGetBytesPerRow(destination)
        let rowBytes = width * 4
        for row in 0..<height {
            memcpy(dstBase.advanced(by: row * dstBPR), srcBase.advanced(by: (y + row) * srcBPR + x * 4), rowBytes)
        }
        return destination
    }

    private static func writePNG(pixelBuffer: CVPixelBuffer, to url: URL) {
        let ciImage = CIImage(cvPixelBuffer: pixelBuffer)
        let context = CIContext(options: nil)
        guard let cgImage = context.createCGImage(ciImage, from: ciImage.extent) else { return }
        guard let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else { return }
        CGImageDestinationAddImage(destination, cgImage, nil)
        CGImageDestinationFinalize(destination)
    }
}

/// Subcomando `dialogs` — observa diálogos modais do app da sessão e diálogos
/// de sistema; para cada um, captura o display inteiro como fonte e grava
/// somente o recorte em pixels nativos do diálogo (fallback do Risco A).
enum WatchDialogsCommand {
    private struct ActiveDialog {
        let dialog: DialogWindow
        let stream: SCStream
        let recorder: DialogRecorder
        let outputURL: URL
        let pngURL: URL
        let startedAt: Date
        var lastSeen: Date
    }

    static func run(_ arguments: Arguments) async throws {
        guard ScreenPermission.explainIfMissing() else {
            throw SpikeError("screen recording permission required")
        }
        let seconds = max(1, arguments.int("seconds") ?? 15)
        let fps = max(1, arguments.int("fps") ?? 30)
        let outDirectory = URL(fileURLWithPath: arguments.string("out-dir") ?? "out/dialogs").standardizedFileURL
        try FileManager.default.createDirectory(at: outDirectory, withIntermediateDirectories: true)
        let logURL = outDirectory.appendingPathComponent("detections.log")
        FileManager.default.createFile(atPath: logURL.path, contents: nil)
        let logHandle = try FileHandle(forWritingTo: logURL)
        defer { try? logHandle.close() }

        func log(_ line: String, toConsole: Bool = true) {
            let stamped = "[\(timestamp())] \(line)"
            if toConsole { Output.info(stamped) }
            if let data = (stamped + "\n").data(using: .utf8) {
                try? logHandle.write(contentsOf: data)
            }
        }

        let sessionPID = arguments.int("pid").map { Int32($0) }
        let mainWindowID = arguments.int("window").map { CGWindowID($0) }
        let extraOwners = Set(
            (arguments.string("system-owners") ?? "")
                .split(separator: ",")
                .map { $0.trimmingCharacters(in: .whitespaces).lowercased() }
                .filter { !$0.isEmpty }
        )
        let debug = arguments.has("debug")
        let forceDisplay = arguments.has("force-display")

        let content: SCShareableContent
        do {
            content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
        } catch {
            throw SpikeError("ScreenCaptureKit failed to list displays: \(error.localizedDescription)")
        }
        let displays = content.displays
        guard !displays.isEmpty else {
            throw SpikeError("no displays available for dialog capture")
        }

        Output.step("watching dialogs for \(seconds)s (session pid=\(sessionPID.map(String.init) ?? "-"), main window=\(mainWindowID.map(String.init) ?? "-"))")
        Output.step("output: \(outDirectory.path)")

        // Diálogos podem coexistir (ex.: modal do app + prompt do sistema).
        // Cada janela de diálogo tem captura própria, como manda o ADR-005.
        var active: [String: ActiveDialog] = [:]
        var announced = Set<String>()
        var debugSeen = Set<CGWindowID>()
        var sequence = 0
        var lastSecureInput: Bool?
        let deadline = Date().addingTimeInterval(Double(seconds))

        // Modo de entrada segura do macOS (ex.: campo de senha do sistema):
        // quando ligado, o sistema bloqueia eventos sintéticos de teclado. O
        // Hermes precisa detectar isso e avisar o cliente (somente leitura).
        func logSecureInputIfChanged() {
            let enabled = IsSecureEventInputEnabled()
            guard enabled != lastSecureInput else { return }
            lastSecureInput = enabled
            log("secure-input=\(enabled ? 1 : 0) (teclado sintético \(enabled ? "bloqueado pelo macOS" : "permitido"))")
        }

        func stopActive(_ current: ActiveDialog, reason: String) async {
            do {
                try await current.stream.stopCapture()
            } catch {
                Output.warn("stop dialog stream failed: \(error.localizedDescription)")
            }
            await current.recorder.finish()
            let elapsed = max(0.1, Date().timeIntervalSince(current.startedAt))
            let fpsText = String(format: "%.1f", Double(current.recorder.appendedFrames) / elapsed)
            log(
                "ended \(reason) window=\(current.dialog.id) kind=\(current.dialog.kind) " +
                "frames=\(current.recorder.appendedFrames) dropped=\(current.recorder.droppedFrames) " +
                "skipped=\(current.recorder.skippedFrames) file=\(current.outputURL.lastPathComponent) (\(fpsText) fps avg)"
            )
            if let err = current.recorder.streamError {
                Output.warn("dialog stream error: \(err)")
            }
            if let err = current.recorder.finishError {
                Output.warn("dialog writer error: \(err)")
            }
        }

        while Date() < deadline {
            logSecureInputIfChanged()
            if debug {
                for window in DialogDetector.debugWindows() where !debugSeen.contains(window.id) {
                    debugSeen.insert(window.id)
                    log(
                        String(
                            format: "debug window id=%u owner=%@ title=%@ layer=%d bounds=%.0f,%.0f %.0fx%.0f",
                            window.id, window.owner, window.title, window.layer,
                            window.bounds.origin.x, window.bounds.origin.y, window.bounds.width, window.bounds.height
                        )
                    )
                }
            }

            let candidates = DialogDetector.candidates(
                sessionPID: sessionPID,
                mainWindowID: mainWindowID,
                extraSystemOwners: extraOwners
            )

            for candidate in candidates where !announced.contains(candidate.key) {
                announced.insert(candidate.key)
                log(
                    String(
                        format: "detected kind=%@ window=%u owner=%@ title=%@ layer=%d bounds=%.0f,%.0f %.0fx%.0f",
                        candidate.kind, candidate.id, candidate.owner, candidate.title, candidate.layer,
                        candidate.bounds.origin.x, candidate.bounds.origin.y, candidate.bounds.width, candidate.bounds.height
                    )
                )
            }

            // Encerra os diálogos que desapareceram da tela.
            for key in Array(active.keys) {
                guard let current = active[key] else { continue }
                if candidates.contains(where: { $0.key == key }) {
                    active[key]?.lastSeen = Date()
                } else if Date().timeIntervalSince(current.lastSeen) > 0.4 {
                    await stopActive(current, reason: "dialog-disappeared")
                    active.removeValue(forKey: key)
                }
            }

            // Inicia a captura de cada diálogo novo (até vários ao mesmo tempo).
            for candidate in candidates where active[candidate.key] == nil {
                // A janela do diálogo pode ser capturável isoladamente pelo
                // ScreenCaptureKit (ex.: NSAlert). Nesse caso a captura direta
                // já vem sem sombra/vizinhança e em pixels nativos. O fallback
                // é capturar o display inteiro e recortar no servidor.
                let fresh = try? await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
                let shareableWindow = forceDisplay ? nil : fresh?.windows.first(where: { $0.windowID == candidate.id })
                let filter: SCContentFilter
                let captureMode: String
                let requestedWidth: Int
                let requestedHeight: Int
                var pixelRect: CGRect
                if let shareableWindow {
                    captureMode = "window"
                    filter = SCContentFilter(desktopIndependentWindow: shareableWindow)
                    let scale = pixelScale(for: filter, fallback: Double(NSScreen.main?.backingScaleFactor ?? 1.0))
                    let rect = contentRect(for: filter, fallback: shareableWindow.frame)
                    requestedWidth = max(2, Int((rect.width * scale).rounded()) & ~1)
                    requestedHeight = max(2, Int((rect.height * scale).rounded()) & ~1)
                    pixelRect = CGRect(x: 0, y: 0, width: requestedWidth, height: requestedHeight)
                    log(
                        String(
                            format: "capture-plan kind=%@ window=%u mode=window filter=%.0f,%.0f %.0fx%.0fpt scale=%.2f output=%dx%dpx",
                            candidate.kind, candidate.id, rect.origin.x, rect.origin.y, rect.width, rect.height,
                            scale, requestedWidth, requestedHeight
                        )
                    )
                } else {
                    // Escolhe o display com maior interseção com o diálogo.
                    guard let display = displays.max(by: {
                        intersectionArea($0.frame, candidate.bounds) < intersectionArea($1.frame, candidate.bounds)
                    }) else { continue }
                    captureMode = "display"
                    filter = SCContentFilter(display: display, excludingWindows: [])
                    let scale = pixelScale(for: filter, fallback: Double(NSScreen.main?.backingScaleFactor ?? 1.0))
                    let rect = contentRect(for: filter, fallback: display.frame)
                    requestedWidth = max(2, Int((rect.width * scale).rounded()) & ~1)
                    requestedHeight = max(2, Int((rect.height * scale).rounded()) & ~1)
                    pixelRect = cropRect(
                        for: candidate.bounds, contentRect: rect, scale: scale,
                        frameWidth: requestedWidth, frameHeight: requestedHeight
                    )
                    guard pixelRect.width >= 2, pixelRect.height >= 2 else {
                        log("skip window=\(candidate.id): crop outside display")
                        try await Task.sleep(nanoseconds: 200_000_000)
                        continue
                    }
                    log(
                        String(
                            format: "capture-plan kind=%@ window=%u mode=display display=%u filter=%.0f,%.0f %.0fx%.0fpt scale=%.2f frame=%dx%dpx crop=%.0f,%.0f %.0fx%.0fpx",
                            candidate.kind, candidate.id, display.displayID,
                            rect.origin.x, rect.origin.y, rect.width, rect.height,
                            scale, requestedWidth, requestedHeight,
                            pixelRect.origin.x, pixelRect.origin.y, pixelRect.width, pixelRect.height
                        )
                    )
                }
                sequence += 1
                let base = "dialog-\(candidate.kind)-\(candidate.id)"
                let outputURL = outDirectory.appendingPathComponent("\(base).mov")
                let pngURL = outDirectory.appendingPathComponent("\(base).png")
                do {
                    let recorder = try DialogRecorder(
                        dialog: candidate, display: displays[0], cropPixelRect: pixelRect,
                        outputURL: outputURL, pngURL: pngURL
                    )
                    let configuration = SCStreamConfiguration()
                    configuration.width = requestedWidth
                    configuration.height = requestedHeight
                    configuration.minimumFrameInterval = CMTime(value: 1, timescale: CMTimeScale(fps))
                    configuration.pixelFormat = kCVPixelFormatType_32BGRA
                    configuration.queueDepth = 5
                    configuration.showsCursor = false
                    configuration.capturesAudio = false
                    let stream = SCStream(filter: filter, configuration: configuration, delegate: recorder)
                    try stream.addStreamOutput(recorder, type: .screen, sampleHandlerQueue: recorder.queue)
                    try await stream.startCapture()
                    active[candidate.key] = ActiveDialog(
                        dialog: candidate, stream: stream, recorder: recorder,
                        outputURL: outputURL, pngURL: pngURL, startedAt: Date(), lastSeen: Date()
                    )
                    log(
                        "recording \(outputURL.lastPathComponent) mode=\(captureMode) " +
                        "crop=\(recorder.width)x\(recorder.height)px"
                    )
                } catch {
                    Output.warn("failed to start dialog capture: \(error.localizedDescription)")
                    log("capture-failed window=\(candidate.id): \(error.localizedDescription)")
                }
            }
            try await Task.sleep(nanoseconds: 200_000_000)
        }

        for key in Array(active.keys) {
            if let current = active[key] {
                await stopActive(current, reason: "watch-timeout")
            }
        }
        active.removeAll()
        logSecureInputIfChanged()
        Output.ok("dialog watch finished (\(sequence) capture(s))")
    }

    private static func cropRect(
        for bounds: CGRect,
        contentRect: CGRect,
        scale: Double,
        frameWidth: Int,
        frameHeight: Int
    ) -> CGRect {
        let localX = (bounds.minX - contentRect.minX) * scale
        let localY = (bounds.minY - contentRect.minY) * scale
        var x = max(0, Int(localX.rounded(.down)))
        var y = max(0, Int(localY.rounded(.down)))
        var width = max(2, Int((bounds.width * scale).rounded()) & ~1)
        var height = max(2, Int((bounds.height * scale).rounded()) & ~1)
        if x % 2 != 0 { x += 1 }
        if y % 2 != 0 { y += 1 }
        if x >= frameWidth { x = max(0, frameWidth - 2) }
        if y >= frameHeight { y = max(0, frameHeight - 2) }
        width = min(width, frameWidth - x)
        height = min(height, frameHeight - y)
        width = max(2, width & ~1)
        height = max(2, height & ~1)
        return CGRect(x: x, y: y, width: width, height: height)
    }

    /// `SCContentFilter.pointPixelScale`/`contentRect` só existem no macOS 14+.
    /// No macOS 13 o pacote usa o backing scale da tela principal como fallback.
    private static func pixelScale(for filter: SCContentFilter, fallback: Double) -> Double {
        if #available(macOS 14.0, *) {
            return Double(filter.pointPixelScale)
        }
        return fallback
    }

    private static func contentRect(for filter: SCContentFilter, fallback: CGRect) -> CGRect {
        if #available(macOS 14.0, *) {
            return filter.contentRect
        }
        return fallback
    }

    private static func intersectionArea(_ lhs: CGRect, _ rhs: CGRect) -> Double {
        let intersection = lhs.intersection(rhs)
        if intersection.isNull || intersection.isEmpty { return 0 }
        return Double(intersection.width * intersection.height)
    }

    private static func timestamp() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss.SSS"
        return formatter.string(from: Date())
    }
}

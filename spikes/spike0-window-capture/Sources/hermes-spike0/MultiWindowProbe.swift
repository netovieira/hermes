import Foundation
import AppKit
import CoreGraphics
import CoreImage
import CoreMedia
import CoreVideo
import ScreenCaptureKit

/// Contador de frames por fluxo — usado no Risco B (N SCStreams simultâneas).
/// Guarda o último frame completo para salvar um PNG de evidência por janela.
final class FrameCounter: NSObject, SCStreamOutput, SCStreamDelegate {
    let queue: DispatchQueue
    private(set) var receivedFrames = 0
    private(set) var completeFrames = 0
    private(set) var stopError: String?
    private var lastPixelBuffer: CVPixelBuffer?

    init(index: Int) {
        self.queue = DispatchQueue(label: "hermes.spike0.probe.\(index)", qos: .userInitiated)
        super.init()
    }

    func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer, of outputType: SCStreamOutputType) {
        guard outputType == .screen else { return }
        receivedFrames += 1
        guard
            let attachmentsArray = CMSampleBufferGetSampleAttachmentsArray(sampleBuffer, createIfNecessary: false) as? [[SCStreamFrameInfo: Any]],
            let attachments = attachmentsArray.first,
            let rawStatus = attachments[SCStreamFrameInfo.status] as? Int,
            let status = SCFrameStatus(rawValue: rawStatus),
            status == .complete
        else {
            return
        }
        completeFrames += 1
        if let imageBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) {
            lastPixelBuffer = imageBuffer
        }
    }

    func stream(_ stream: SCStream, didStopWithError error: Error) {
        queue.async { [weak self] in
            self?.stopError = error.localizedDescription
        }
    }

    /// Salva o último frame completo como PNG (chamado depois de `stopCapture`).
    func writeSnapshot(to url: URL) -> Bool {
        var saved = false
        queue.sync {
            guard let pixelBuffer = lastPixelBuffer else { return }
            let ciImage = CIImage(cvPixelBuffer: pixelBuffer)
            let context = CIContext(options: nil)
            guard let cgImage = context.createCGImage(ciImage, from: ciImage.extent) else { return }
            let representation = NSBitmapImageRep(cgImage: cgImage)
            guard let png = representation.representation(using: .png, properties: [:]) else { return }
            do {
                try png.write(to: url)
                saved = true
            } catch {
                saved = false
            }
        }
        return saved
    }
}

private struct WindowProbeSummary: Codable {
    let windowId: Int
    let app: String
    let title: String
    let width: Int
    let height: Int
    let receivedFrames: Int
    let completeFrames: Int
    let measuredFps: Double
    let snapshot: String?
    let error: String?
}

private struct MultiProbeSummary: Codable {
    let elapsedSeconds: Double
    let requestedFps: Int
    let streams: [WindowProbeSummary]
    let totalCompleteFrames: Int
    let aggregateFps: Double
}

/// Subcomando `multi` — inicia uma SCStream por janela, simultaneamente, e mede
/// quantos frames cada fluxo entrega. Responde o Risco B no nível da captura:
/// o macOS consegue alimentar N fluxos de janela ao mesmo tempo?
enum MultiCommand {
    private struct ProbeSession {
        let windowId: CGWindowID
        let app: String
        let title: String
        let width: Int
        let height: Int
        let stream: SCStream
        let counter: FrameCounter
    }

    static func run(_ arguments: Arguments) async throws {
        guard ScreenPermission.explainIfMissing() else {
            throw SpikeError("screen recording permission required")
        }

        let rawIds = try arguments.requireString("windows")
        let ids = rawIds
            .split(separator: ",")
            .compactMap { CGWindowID($0.trimmingCharacters(in: .whitespaces)) }
        guard ids.count >= 2 else {
            throw SpikeError("--windows needs at least two comma-separated window ids (example: --windows 123,456)")
        }
        guard Set(ids).count == ids.count else {
            throw SpikeError("--windows contains duplicated ids")
        }

        let seconds = try arguments.requireInt("seconds")
        guard seconds > 0 else {
            throw SpikeError("--seconds must be greater than zero")
        }
        let fps = max(1, arguments.int("fps") ?? 30)
        let outDirectory = URL(fileURLWithPath: arguments.string("out-dir") ?? "out/risk-b").standardizedFileURL
        try FileManager.default.createDirectory(at: outDirectory, withIntermediateDirectories: true)

        // Prepara todas as streams antes de iniciar (evita medir tempo de setup).
        var sessions: [ProbeSession] = []
        for (index, id) in ids.enumerated() {
            let (filter, window) = try await StreamSupport.makeFilter(for: id)
            let scale = StreamSupport.backingScale(for: window, override: arguments.int("scale"))
            let size = StreamSupport.pixelSize(for: window, scale: scale)
            let configuration = StreamSupport.makeConfiguration(width: size.width, height: size.height, fps: fps)
            let counter = FrameCounter(index: index)
            let stream = SCStream(filter: filter, configuration: configuration, delegate: counter)
            try stream.addStreamOutput(counter, type: .screen, sampleHandlerQueue: counter.queue)

            let app = window.owningApplication?.applicationName ?? "unknown app"
            let title = window.title?.isEmpty == false ? window.title! : "(untitled)"
            sessions.append(
                ProbeSession(windowId: id, app: app, title: title, width: size.width, height: size.height, stream: stream, counter: counter)
            )
            Output.step("prepared window \(id): \(app) — \(title) @ \(size.width)x\(size.height)")
        }

        // Inicia todas em paralelo.
        let startedAt = Date()
        try await withThrowingTaskGroup(of: Void.self) { group in
            for session in sessions {
                group.addTask { try await session.stream.startCapture() }
            }
            try await group.waitForAll()
        }
        Output.ok("capturing \(sessions.count) windows simultaneously for \(seconds)s...")

        try await Task.sleep(nanoseconds: UInt64(seconds) * 1_000_000_000)

        // Encerra todas em paralelo.
        try await withThrowingTaskGroup(of: Void.self) { group in
            for session in sessions {
                group.addTask { try await session.stream.stopCapture() }
            }
            try await group.waitForAll()
        }
        let elapsed = max(0.001, Date().timeIntervalSince(startedAt))

        let streamSummaries = sessions.map { session -> WindowProbeSummary in
            let complete = session.counter.completeFrames
            let snapshotURL = outDirectory.appendingPathComponent("window-\(session.windowId).png")
            let snapshot = session.counter.writeSnapshot(to: snapshotURL) ? snapshotURL.path : nil
            return WindowProbeSummary(
                windowId: Int(session.windowId),
                app: session.app,
                title: session.title,
                width: session.width,
                height: session.height,
                receivedFrames: session.counter.receivedFrames,
                completeFrames: complete,
                measuredFps: Double(complete) / elapsed,
                snapshot: snapshot,
                error: session.counter.stopError
            )
        }
        let totalComplete = streamSummaries.reduce(0) { $0 + $1.completeFrames }
        let summary = MultiProbeSummary(
            elapsedSeconds: elapsed,
            requestedFps: fps,
            streams: streamSummaries,
            totalCompleteFrames: totalComplete,
            aggregateFps: Double(totalComplete) / elapsed
        )

        Output.info("")
        Output.ok("multi-window probe finished in \(String(format: "%.2f", elapsed))s")
        for stream in streamSummaries {
            Output.info(
                "  [\(stream.windowId)] \(stream.app) — \(stream.title): " +
                "\(stream.completeFrames) complete frames (\(String(format: "%.1f", stream.measuredFps)) fps), " +
                "\(stream.receivedFrames) received" +
                (stream.snapshot.map { ", snapshot: \($0)" } ?? "") +
                (stream.error.map { ", error: \($0)" } ?? "")
            )
        }
        Output.info("  aggregate: \(String(format: "%.1f", summary.aggregateFps)) fps across \(streamSummaries.count) streams")

        let summaryURL = outDirectory.appendingPathComponent("summary.json")
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(summary).write(to: summaryURL)
        Output.info("  summary: \(summaryURL.path)")

        if streamSummaries.contains(where: { $0.completeFrames == 0 }) {
            throw SpikeError("at least one window stream received zero complete frames — see summary.json")
        }
    }
}

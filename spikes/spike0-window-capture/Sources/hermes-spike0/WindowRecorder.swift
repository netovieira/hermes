import Foundation
import AVFoundation
import CoreMedia
import CoreVideo
import ScreenCaptureKit

/// Grava uma única janela (SCStream → AVAssetWriter → .mov).
///
/// Todo o acesso ao writer acontece na `queue` serial; os contadores públicos
/// só devem ser lidos depois de `finish()` retornar.
final class WindowRecorder: NSObject, SCStreamOutput, SCStreamDelegate {
    let queue = DispatchQueue(label: "hermes.spike0.recorder", qos: .userInitiated)

    private let outputURL: URL
    private let width: Int
    private let height: Int
    private var writer: AVAssetWriter?
    private var input: AVAssetWriterInput?
    private var adaptor: AVAssetWriterInputPixelBufferAdaptor?
    private var sessionStarted = false
    private var finishing = false

    private(set) var appendedFrames = 0
    private(set) var droppedFrames = 0
    private(set) var skippedFrames = 0
    private(set) var streamError: String?
    private(set) var finishError: String?

    init(outputURL: URL, width: Int, height: Int) throws {
        self.outputURL = outputURL
        self.width = width
        self.height = height
        super.init()
        try prepareWriter()
    }

    private func prepareWriter() throws {
        let fileManager = FileManager.default
        try fileManager.createDirectory(at: outputURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        if fileManager.fileExists(atPath: outputURL.path) {
            try fileManager.removeItem(at: outputURL)
        }

        let writer = try AVAssetWriter(outputURL: outputURL, fileType: .mov)
        let videoSettings: [String: Any] = [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: width,
            AVVideoHeightKey: height,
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
            throw SpikeError("AVAssetWriter rejected the video input")
        }
        writer.add(input)
        guard writer.startWriting() else {
            throw SpikeError("AVAssetWriter failed to start: \(writer.error?.localizedDescription ?? "unknown error")")
        }

        self.writer = writer
        self.input = input
        self.adaptor = adaptor
    }

    /// Callback do SCStream (executado na `queue`).
    func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer, of outputType: SCStreamOutputType) {
        guard outputType == .screen, !finishing else { return }
        guard let writer, let input, let adaptor else { return }

        // Anexos do frame trazem o status; só gravamos frames completos.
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

        let presentationTime = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)
        if !sessionStarted {
            writer.startSession(atSourceTime: presentationTime)
            sessionStarted = true
        }

        guard input.isReadyForMoreMediaData else {
            droppedFrames += 1
            return
        }

        if adaptor.append(imageBuffer, withPresentationTime: presentationTime) {
            appendedFrames += 1
        } else {
            droppedFrames += 1
            if finishError == nil {
                finishError = writer.error?.localizedDescription ?? "pixel buffer append failed"
            }
        }
    }

    /// A SCStream parou sozinha (ex.: janela fechada ou permissão revogada).
    func stream(_ stream: SCStream, didStopWithError error: Error) {
        queue.async { [weak self] in
            self?.streamError = error.localizedDescription
        }
    }

    /// Finaliza o arquivo e espera o AVAssetWriter concluir.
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
                    // Nenhum frame gravado — cancela para não deixar arquivo corrompido.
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
}

/// Subcomando `record` — grava uma janela isolada por N segundos.
enum RecordCommand {
    static func run(_ arguments: Arguments) async throws {
        guard ScreenPermission.explainIfMissing() else {
            throw SpikeError("screen recording permission required")
        }

        let windowID = CGWindowID(try arguments.requireInt("window"))
        let seconds = try arguments.requireInt("seconds")
        guard seconds > 0 else {
            throw SpikeError("--seconds must be greater than zero")
        }
        let fps = max(1, arguments.int("fps") ?? 30)
        let outPath = arguments.string("out") ?? "out/risk-a-window-\(windowID).mov"
        let outURL = URL(fileURLWithPath: outPath).standardizedFileURL

        let (filter, window) = try await StreamSupport.makeFilter(for: windowID)
        let scale = StreamSupport.backingScale(for: window, override: arguments.int("scale"))
        let size = StreamSupport.pixelSize(for: window, scale: scale)
        let configuration = StreamSupport.makeConfiguration(width: size.width, height: size.height, fps: fps)

        let appName = window.owningApplication?.applicationName ?? "unknown app"
        let title = window.title?.isEmpty == false ? window.title! : "(untitled)"
        Output.step("target: \(appName) — \(title) (window id \(windowID))")
        Output.step("capture: \(size.width)x\(size.height) px @ \(fps) fps, scale \(scale)")
        Output.step("output: \(outURL.path)")

        let recorder = try WindowRecorder(outputURL: outURL, width: size.width, height: size.height)
        let stream = SCStream(filter: filter, configuration: configuration, delegate: recorder)
        try stream.addStreamOutput(recorder, type: .screen, sampleHandlerQueue: recorder.queue)

        let startedAt = Date()
        try await stream.startCapture()
        // Época absoluta para correlacionar eventos externos (ex.: alvo controlado)
        // com os tempos relativos extraídos dos quadros do .mov.
        Output.step("capture started at epoch \(String(format: "%.3f", startedAt.timeIntervalSince1970))")
        Output.ok("recording for \(seconds)s — interact with the target window NOW (open menus, dialogs, popups)")

        try await Task.sleep(nanoseconds: UInt64(seconds) * 1_000_000_000)
        try await stream.stopCapture()
        await recorder.finish()
        let elapsed = max(0.001, Date().timeIntervalSince(startedAt))

        Output.info("")
        Output.ok("recording finished")
        Output.info("  target:          \(appName) — \(title) [\(Int(windowID))] \(size.width)x\(size.height) px, scale \(scale), requested \(fps) fps")
        Output.info("  appended frames: \(recorder.appendedFrames) (\(String(format: "%.1f", Double(recorder.appendedFrames) / elapsed)) fps)")
        Output.info("  dropped frames:  \(recorder.droppedFrames)")
        Output.info("  skipped frames:  \(recorder.skippedFrames) (non-complete status, expected while idle)")
        Output.info("  file:            \(outURL.path)")

        if let streamError = recorder.streamError {
            Output.warn("stream stopped with error: \(streamError)")
        }
        if let finishError = recorder.finishError {
            throw SpikeError("recording finished with writer error: \(finishError)")
        }
        if recorder.appendedFrames == 0 {
            throw SpikeError(
                "no frames were recorded. Make sure the window stays visible on screen, the app is not minimized, " +
                "and screen recording permission is granted."
            )
        }
    }
}

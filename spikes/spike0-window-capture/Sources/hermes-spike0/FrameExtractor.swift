import AppKit
import AVFoundation
import CoreMedia
import Foundation

/// Subcomando `frames` — extrai quadros PNG de um `.mov` gravado pelo Spike 0.
///
/// Serve para revisar o resultado do Risco A sem abrir o QuickTime: os PNGs
/// podem ser copiados para outra máquina e inspecionados visualmente.
enum FramesCommand {
    static func run(_ arguments: Arguments) async throws {
        let inputURL = URL(fileURLWithPath: try arguments.requireString("input")).standardizedFileURL
        guard FileManager.default.fileExists(atPath: inputURL.path) else {
            throw SpikeError("input movie not found: \(inputURL.path)")
        }

        let outDirectory = URL(fileURLWithPath: arguments.string("out-dir") ?? "out/frames").standardizedFileURL
        try FileManager.default.createDirectory(at: outDirectory, withIntermediateDirectories: true)

        let asset = AVURLAsset(url: inputURL)
        let duration = try await asset.load(.duration).seconds
        let times: [Double]
        if let rawTimes = arguments.string("times"), !rawTimes.isEmpty {
            times = rawTimes
                .split(separator: ",")
                .compactMap { Double($0.trimmingCharacters(in: .whitespaces)) }
                .filter { $0 >= 0 }
            guard !times.isEmpty else {
                throw SpikeError("--times must be a comma-separated list of seconds (example: --times 1,3,5)")
            }
        } else {
            let step = max(0.5, arguments.double("every") ?? 1.0)
            var generated: [Double] = []
            var cursor = 0.0
            while cursor < duration {
                generated.append(cursor)
                cursor += step
            }
            times = generated
        }

        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.requestedTimeToleranceBefore = .zero
        generator.requestedTimeToleranceAfter = .zero

        Output.step("movie: \(inputURL.path) (\(String(format: "%.2f", duration))s)")
        var written = 0
        for seconds in times {
            let clamped = min(max(0, seconds), max(0, duration - 0.05))
            let requested = CMTime(seconds: clamped, preferredTimescale: 600)
            do {
                let result = try await generator.image(at: requested)
                let bitmap = NSBitmapImageRep(cgImage: result.image)
                guard let png = bitmap.representation(using: .png, properties: [:]) else {
                    Output.warn("frame at \(String(format: "%.2f", seconds))s: PNG encoding failed")
                    continue
                }
                let fileName = String(format: "frame-%06.2fs.png", seconds)
                let fileURL = outDirectory.appendingPathComponent(fileName)
                try png.write(to: fileURL)
                let actual = result.actualTime.seconds
                Output.info(
                    "  \(fileName): \(Int(result.image.width))x\(Int(result.image.height)) px " +
                    "(actual \(String(format: "%.2f", actual))s)"
                )
                written += 1
            } catch {
                Output.warn("frame at \(String(format: "%.2f", seconds))s failed: \(error.localizedDescription)")
            }
        }
        guard written > 0 else {
            throw SpikeError("no frames could be extracted from \(inputURL.path)")
        }
        Output.ok("\(written) frame(s) written to \(outDirectory.path)")
    }
}

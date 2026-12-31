import Foundation
import AVFoundation

nonisolated enum EPAudioAnalysis {
    static func waveform(from url: URL) async throws -> [Double] {
        try await pcm(from: url).waveform
    }

    /// Full bounded PCM decode also detects files that end before their declared frame count.
    static func pcm(from url: URL) async throws -> EPPCMAnalysis {
        try await Task.detached(priority: .utility) {
            let file = try AVAudioFile(forReading: url, commonFormat: .pcmFormatFloat32, interleaved: false)
            let format = file.processingFormat
            guard file.length > 0, format.sampleRate > 0,
                  Double(file.length) / format.sampleRate <= 61,
                  format.channelCount > 0, format.channelCount <= 8,
                  let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 8192) else {
                throw EPFailure.message(String(localized: "音訊沒有可解碼的聲音，或已超過六十秒。", bundle: EPInterfaceLanguage.bundle))
            }
            let count = 120
            var sums = [Double](repeating: 0, count: count)
            var counts = [Int](repeating: 0, count: count)
            var position: AVAudioFramePosition = 0
            while position < file.length {
                try Task.checkCancellation()
                try file.read(into: buffer)
                guard buffer.frameLength > 0, let channels = buffer.floatChannelData else { break }
                for i in 0..<Int(buffer.frameLength) {
                    var energy = 0.0
                    for channel in 0..<Int(format.channelCount) {
                        let sample = Double(channels[channel][i])
                        guard sample.isFinite else { throw EPFailure.message(String(localized: "音訊資料損壞，請重新錄音。", bundle: EPInterfaceLanguage.bundle)) }
                        energy += sample * sample
                    }
                    let bin = min(count - 1, Int((position + Int64(i)) * Int64(count) / file.length))
                    sums[bin] += energy / Double(format.channelCount)
                    counts[bin] += 1
                }
                position += Int64(buffer.frameLength)
            }
            guard position == file.length else { throw EPFailure.message(String(localized: "音檔未完整寫入，請重新錄音。", bundle: EPInterfaceLanguage.bundle)) }
            let waveform = zip(sums, counts).map { sum, count in
                min(1, max(0, sqrt(sum / Double(max(1, count))) * 3))
            }
            return EPPCMAnalysis(decodedDuration: Double(position) / format.sampleRate,
                waveform: waveform, rootMeanSquare: sqrt(sums.reduce(0, +) / Double(max(1, counts.reduce(0, +)))))
        }.value
    }
}

nonisolated enum EPRecordedFileInspector {
    static func inspect(_ url: URL) async throws -> EPRecordingInspection {
        guard FileManager.default.fileExists(atPath: url.path) else { throw EPFailure.message(String(localized: "找不到錄音檔案，請重試錄音。", bundle: EPInterfaceLanguage.bundle)) }
        let values = try url.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey])
        let size = values.fileSize ?? 0
        guard values.isRegularFile == true, size > 0, size <= 2_000_000 else {
            throw EPFailure.message(size > 2_000_000 ? String(localized: "音檔超過 2 MB，請重新錄製較短片段。", bundle: EPInterfaceLanguage.bundle) : String(localized: "音檔是空的，請重新錄音。", bundle: EPInterfaceLanguage.bundle))
        }
        let asset = AVURLAsset(url: url)
        let playable = try await asset.load(.isPlayable)
        let duration = try await asset.load(.duration).seconds
        guard playable, duration.isFinite, duration >= 1, duration <= 60.1 else {
            throw EPFailure.message(String(localized: "錄音需為一至六十秒的可播放音檔，請重新錄製。", bundle: EPInterfaceLanguage.bundle))
        }
        let decoded = try await EPAudioAnalysis.pcm(from: url)
        guard abs(decoded.decodedDuration - duration) <= 0.25 else {
            throw EPFailure.message(String(localized: "音檔長度與可解碼內容不一致，請重新錄製。", bundle: EPInterfaceLanguage.bundle))
        }
        return EPRecordingInspection(duration: duration, byteCount: size,
            waveform: decoded.waveform, quiet: decoded.rootMeanSquare < 0.003)
    }
}

nonisolated enum EPSoundEdit {
    // A linked envelope avoids shifting the stereo image in quiet passages.
    @concurrent static func render(source: URL, destination: URL, start: Double, end: Double,
                                   gain: Double, gate: Bool, fade: Bool) async throws -> EPRecordingInspection {
        guard start.isFinite, end.isFinite, start >= 0, end - start >= 1, end <= 60.1,
              (0.25...2).contains(gain) else { throw CocoaError(.fileReadCorruptFile) }
        do {
            let pcm = destination.deletingPathExtension().appendingPathExtension("caf")
            defer { try? FileManager.default.removeItem(at: pcm) }
            try process(source: source, destination: pcm, start: start, end: end,
                        gain: gain, gate: gate, fade: fade)
            let asset = AVURLAsset(url: pcm)
            guard let exporter = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetAppleM4A) else {
                throw CocoaError(.fileWriteUnknown)
            }
            if #available(macOS 15.0, iOS 18.0, *) {
                try await exporter.export(to: destination, as: .m4a)
            } else {
                exporter.outputURL = destination
                exporter.outputFileType = .m4a
                await exporter.export()
                if let error = exporter.error { throw error }
            }
            return try await EPRecordedFileInspector.inspect(destination)
        } catch {
            try? FileManager.default.removeItem(at: destination)
            throw error
        }
    }

    private static func process(source: URL, destination: URL, start: Double, end: Double,
                                gain: Double, gate: Bool, fade: Bool) throws {
        let input = try AVAudioFile(forReading: source, commonFormat: .pcmFormatFloat32, interleaved: false)
        let format = input.processingFormat
        let rate = format.sampleRate
        let channels = Int(format.channelCount)
        guard (8000...192000).contains(rate), (1...2).contains(channels),
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 4096) else { throw CocoaError(.fileReadCorruptFile) }
        let output = try AVAudioFile(forWriting: destination, settings: format.settings,
                                     commonFormat: .pcmFormatFloat32, interleaved: false)
        defer { if #available(macOS 15.0, iOS 18.0, *) { output.close() } }
        input.framePosition = AVAudioFramePosition(start * rate)
        let count = min(input.length - input.framePosition, AVAudioFramePosition(((end - start) * rate).rounded()))
        let ramp = max(1, min(Int(rate * 0.65), Int(count) / 3))
        var written: Int64 = 0
        var envelope: Float = 0
        let release = Float(exp(-1 / (rate * 0.08)))
        while written < count {
            try Task.checkCancellation()
            try input.read(into: buffer, frameCount: AVAudioFrameCount(min(4096, count - written)))
            guard let planes = buffer.floatChannelData, buffer.frameLength > 0 else { throw CocoaError(.fileReadCorruptFile) }
            for index in 0..<Int(buffer.frameLength) {
                let frame = Int(written) + index
                let distance = min(frame, Int(count) - frame - 1)
                let edge = fade ? min(1, Float(distance) / Float(ramp)) : 1
                envelope *= release
                for channel in 0..<channels { envelope = max(envelope, abs(planes[channel][index])) }
                let attenuation: Float = gate ? min(1, max(0.12, envelope / 0.012)) : 1
                for channel in 0..<channels {
                    let sample = planes[channel][index] * Float(gain) * attenuation * edge
                    planes[channel][index] = min(1, max(-1, sample))
                }
            }
            try output.write(from: buffer)
            written += Int64(buffer.frameLength)
        }
    }
}

import AVFoundation
import PhotosUI
import Speech
import SwiftUI

struct EPWebMediaSettings: View {
    @Binding var options: EPWebOptions
    let audioURL: URL?
    @Binding var working: Bool
    @State private var clip: PhotosPickerItem?
    @State private var transcribe = false
    @State private var note: String?
    var body: some View {
        Section {
            PhotosPicker(selection: $clip, matching: .videos) {
                Label(epText("動態郵票 · 選短片", "Video stamp · Pick a clip"), systemImage: "video.badge.plus")
            }.disabled(working)
                .onChange(of: clip) { _, value in if value != nil { working = true } }
                .task(id: clip) {
                    guard let clip else { return }
                    defer {
                        working = false
                        self.clip = nil
                    }
                    do {
                        note = nil
                        guard let movie = try await clip.loadTransferable(type: EPStampMovie.self) else {
                            throw CocoaError(.fileReadCorruptFile)
                        }
                        defer { try? FileManager.default.removeItem(at: movie.url) }
                        let data = try await Self.video(movie.url)
                        try Task.checkCancellation()
                        options.stamp = data
                    } catch { note = epText("短片無法轉換，請換一段影片。", "Could not convert the clip. Choose another.") }
                }
            if options.stamp != nil {
                Button(epText("移除動態郵票", "Remove video stamp"), role: .destructive) { options.stamp = nil }
            }
            Text(epText("嵌入影片開頭最多 5 秒，移除聲音及位置資訊。", "Embed up to five seconds without audio or location metadata."))
                .font(.footnote)
        }
        if audioURL != nil {
            Section(epText("同步字幕", "Captions")) {
                if #available(iOS 26, macOS 26, *) {
                    Button(epText("裝置端語音辨識", "Transcribe on device"), systemImage: "captions.bubble") {
                        working = true
                        transcribe = true
                    }.disabled(working || !options.captions.isEmpty)
                        .task(id: transcribe) {
                            guard transcribe, let audioURL else { return }
                            defer {
                                working = false
                                transcribe = false
                            }
                            do {
                                note = nil
                                let lines = try await Self.recognize(audioURL, language: epText("zh-TW", "en-US"))
                                try Task.checkCancellation()
                                guard !lines.isEmpty else { throw CocoaError(.fileReadCorruptFile) }
                                options.times = lines.map(\.0)
                                options.captions = lines.map(\.1).joined(separator: "\n")
                                options.original = options.captions
                            } catch {
                                note = epText(
                                    "未安裝適用的語音模型或未辨識到人聲，可直接輸入字幕。",
                                    "No installed model or speech detected. Enter captions manually.")
                            }
                        }
                }
                TextField(epText("每行一句，可手動輸入", "One caption per line"), text: $options.captions, axis: .vertical)
                    .lineLimit(2...8).disabled(working)
                Text(
                    epText(
                        "辨識語言跟隨 App。手動字幕會平均分配時間，匯出前請核對內容。",
                        "Uses the app language. Manual lines share the duration equally. Review before export.")
                ).font(.footnote)
            }
        }
        if working { ProgressView() }
        if let note { Text(note).foregroundStyle(.secondary) }

    }

    @available(iOS 26, macOS 26, *)
    @concurrent static func recognize(_ url: URL, language: String) async throws -> [(Double, String)] {
        guard let locale = await SpeechTranscriber.supportedLocale(equivalentTo: Locale(identifier: language)) else {
            throw CocoaError(.featureUnsupported)
        }
        let module = SpeechTranscriber(
            locale: locale, transcriptionOptions: [], reportingOptions: [], attributeOptions: [.audioTimeRange])
        guard await AssetInventory.status(forModules: [module]) == .installed else {
            throw CocoaError(.featureUnsupported)
        }
        let analyzer = SpeechAnalyzer(modules: [module])
        let stream = module.results
        try await analyzer.start(inputAudioFile: AVAudioFile(forReading: url), finishAfterFile: true)
        var lines = [(Double, String)]()
        for try await result in stream {
            try Task.checkCancellation()
            let line = String(result.text.characters).replacingOccurrences(of: "\n", with: " ").trimmingCharacters(
                in: .whitespaces)
            if !line.isEmpty && result.range.start.seconds.isFinite { lines.append((result.range.start.seconds, line)) }
        }
        return lines
    }

    @concurrent static func video(_ source: URL) async throws -> Data {
        let clip = AVURLAsset(url: source)
        let composition = AVMutableComposition()
        guard let track = try await clip.loadTracks(withMediaType: .video).first,
            let output = composition.addMutableTrack(
                withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid)
        else { throw CocoaError(.fileReadCorruptFile) }
        let range = try await track.load(.timeRange)
        try output.insertTimeRange(
            CMTimeRange(start: range.start, duration: min(range.duration, CMTime(seconds: 5, preferredTimescale: 600))),
            of: track, at: .zero)
        output.preferredTransform = try await track.load(.preferredTransform)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".mp4")
        defer { try? FileManager.default.removeItem(at: url) }
        guard let exporter = AVAssetExportSession(asset: composition, presetName: AVAssetExportPreset640x480) else {
            throw CocoaError(.fileWriteUnknown)
        }
        exporter.metadata = []
        try await exporter.export(to: url, as: .mp4)
        let data = try Data(contentsOf: url)
        guard data.count < 5_000_000 else { throw CocoaError(.fileWriteOutOfSpace) }
        return data
    }
}

private struct EPStampMovie: Transferable {
    let url: URL
    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(importedContentType: .movie) { file in
            let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
                .appendingPathExtension(file.file.pathExtension)
            try FileManager.default.copyItem(at: file.file, to: url)
            return EPStampMovie(url: url)
        }
    }
}

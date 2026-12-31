#if os(iOS)
    import SwiftUI
    import AVFoundation
    import UniformTypeIdentifiers

    struct EPFilmFile: FileDocument {
        static let readableContentTypes: [UTType] = [.mpeg4Movie]
        let data: Data
        init(data: Data) { self.data = data }
        init(configuration: ReadConfiguration) throws {
            guard let bytes = configuration.file.regularFileContents else { throw CocoaError(.fileReadCorruptFile) }
            data = bytes
        }
        func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
            FileWrapper(regularFileWithContents: data)
        }
    }

    enum EPFilm {
        @MainActor static func make(_ card: EPCard, store: EPStore) async throws -> EPFilmFile {
            guard !card.isLocked, !card.needsMediaDownload, card.kind != .received || card.openedAt != nil else {
                throw CocoaError(.fileReadNoPermission)
            }
            let audio = store.fileURL(card.audioFile)
            if card.hasSound && audio == nil { throw CocoaError(.fileNoSuchFile) }
            var pages = [Data]()
            let count = 1 + (card.albumPhotos?.count ?? 0)
            for index in 0...count {
                try Task.checkCancellation()
                let page = try EPCardImageDocument(
                    card: card, imageURL: store.fileURL(card.imageFile), back: index == count,
                    albumPage: index == count ? 0 : index, forWeb: true)
                pages.append(page.data)
                await Task.yield()
            }
            return try await EPFilmFile(data: encode(pages, audio: audio))
        }

        @concurrent static func encode(_ pages: [Data], audio: URL?) async throws -> Data {
            let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            defer { try? FileManager.default.removeItem(at: folder) }
            let silent = folder.appendingPathComponent("frames.mp4")
            let final = folder.appendingPathComponent("EchoPost.mp4")
            let source = audio.map { AVURLAsset(url: $0) }
            let soundTime = try await source?.load(.duration)
            let seconds = max(Double(pages.count) * 2.5, soundTime?.seconds ?? 0)
            guard seconds.isFinite, seconds <= 120, !pages.isEmpty else { throw CocoaError(.fileReadCorruptFile) }
            let writer = try AVAssetWriter(outputURL: silent, fileType: .mp4)
            let w = 720
            let h = 960
            let input = AVAssetWriterInput(
                mediaType: .video,
                outputSettings: [AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: w, AVVideoHeightKey: h])
            let adaptor = AVAssetWriterInputPixelBufferAdaptor(
                assetWriterInput: input,
                sourcePixelBufferAttributes: [
                    kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
                    kCVPixelBufferWidthKey as String: w, kCVPixelBufferHeightKey as String: h,
                    kCVPixelBufferCGImageCompatibilityKey as String: true,
                    kCVPixelBufferCGBitmapContextCompatibilityKey as String: true,
                ])
            guard writer.canAdd(input) else { throw CocoaError(.fileWriteUnknown) }
            writer.add(input)
            guard writer.startWriting() else { throw writer.error ?? CocoaError(.fileWriteUnknown) }
            writer.startSession(atSourceTime: .zero)
            defer { if writer.status == .writing { writer.cancelWriting() } }
            let frames = Int(ceil(seconds * 12))
            var lastIndex = -1
            var image: CGImage?
            for frame in 0..<frames {
                try Task.checkCancellation()
                let position = Double(frame) * Double(pages.count) / Double(frames)
                let index = Int(position)
                if lastIndex != index {
                    image = UIImage(data: pages[index])?.cgImage
                    lastIndex = index
                }
                guard let image else { throw CocoaError(.fileReadCorruptFile) }
                var waits = 0
                while !input.isReadyForMoreMediaData {
                    guard writer.status == .writing, waits < 2000 else {
                        throw writer.error ?? CocoaError(.fileWriteUnknown)
                    }
                    try await Task.sleep(for: .milliseconds(5))
                    waits += 1
                }
                try autoreleasepool {
                    var buffer: CVPixelBuffer?
                    guard let pool = adaptor.pixelBufferPool,
                        CVPixelBufferPoolCreatePixelBuffer(nil, pool, &buffer) == kCVReturnSuccess, let buffer
                    else { throw CocoaError(.fileWriteUnknown) }
                    CVPixelBufferLockBaseAddress(buffer, [])
                    do {
                        defer { CVPixelBufferUnlockBaseAddress(buffer, []) }
                        guard
                            let ctx = CGContext(
                                data: CVPixelBufferGetBaseAddress(buffer), width: w, height: h, bitsPerComponent: 8,
                                bytesPerRow: CVPixelBufferGetBytesPerRow(buffer), space: CGColorSpaceCreateDeviceRGB(),
                                bitmapInfo: CGBitmapInfo.byteOrder32Little.rawValue
                                    | CGImageAlphaInfo.premultipliedFirst.rawValue)
                        else { throw CocoaError(.fileWriteUnknown) }
                        ctx.setFillColor(red: 0.96, green: 0.94, blue: 0.89, alpha: 1)
                        ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))
                        let phase = position - Double(index)
                        let factor = min(652 / CGFloat(image.width), 884 / CGFloat(image.height)) * (1 + 0.035 * phase)
                        let width = CGFloat(image.width) * factor
                        let height = CGFloat(image.height) * factor
                        ctx.setAlpha(min(1, min(phase, 1 - phase) * Double(frames) / Double(pages.count) / 3))
                        ctx.draw(
                            image, in: CGRect(x: (720 - width) / 2, y: (960 - height) / 2, width: width, height: height)
                        )
                    }
                    guard adaptor.append(buffer, withPresentationTime: CMTime(value: Int64(frame), timescale: 12))
                    else { throw writer.error ?? CocoaError(.fileWriteUnknown) }
                }
            }
            input.markAsFinished()
            writer.endSession(atSourceTime: CMTime(value: Int64(frames), timescale: 12))
            await writer.finishWriting()
            guard writer.status == .completed else { throw writer.error ?? CocoaError(.fileWriteUnknown) }
            guard let source, let soundTime else { return try Data(contentsOf: silent) }
            let video = AVURLAsset(url: silent)
            let composition = AVMutableComposition()
            guard let picture = try await video.loadTracks(withMediaType: .video).first,
                let track = try await source.loadTracks(withMediaType: .audio).first,
                let target = composition.addMutableTrack(
                    withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid),
                let sound = composition.addMutableTrack(
                    withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)
            else { throw CocoaError(.fileReadCorruptFile) }
            try target.insertTimeRange(
                CMTimeRange(start: .zero, duration: try await video.load(.duration)), of: picture, at: .zero)
            try sound.insertTimeRange(CMTimeRange(start: .zero, duration: soundTime), of: track, at: .zero)
            guard let exporter = AVAssetExportSession(asset: composition, presetName: AVAssetExportPresetHighestQuality)
            else { throw CocoaError(.fileWriteUnknown) }
            try await exporter.export(to: final, as: .mp4)
            return try Data(contentsOf: final)
        }
    }

    struct EPPrintCard: View {
        let card: EPCard
        let store: EPStore
        let code: String
        let expires: Date
        @State private var issue: String?
        var body: some View {
            Button(epText("列印 QR 明信片", "Print QR postcard"), systemImage: "printer") {
                do {
                    guard expires > .now, !card.isLocked, !card.needsMediaDownload else {
                        throw EPFailure.message(epText("請確認領取碼及媒體。", "Check the code and media."))
                    }
                    let file = try EPCardImageDocument(
                        card: card, imageURL: store.fileURL(card.imageFile), back: false, forWeb: true)
                    guard let front = UIImage(data: file.data), let qr = EPPostcardQR.image(code) else {
                        throw CocoaError(.fileReadCorruptFile)
                    }
                    let sheet = VStack(spacing: 12) {
                        Image(uiImage: front).resizable().scaledToFit().frame(width: 470, height: 530)
                        HStack(spacing: 24) {
                            qr.resizable().interpolation(.none).scaledToFit().frame(width: 126, height: 126).padding(12)
                            VStack(alignment: .leading, spacing: 8) {
                                Text("EchoPost").font(.title)
                                Text(code).font(.headline.monospaced())
                                Text(epText("有效至 ", "Until ") + expires.formatted()).font(.caption)
                            }
                        }
                    }.frame(width: 530, height: 720).foregroundStyle(.black).background(.white).environment(
                        \.colorScheme, .light)
                    let renderer = ImageRenderer(content: sheet)
                    renderer.scale = 3
                    guard let image = renderer.uiImage else { throw CocoaError(.fileWriteUnknown) }
                    let printer = UIPrintInteractionController.shared
                    printer.printingItem = image
                    if let window = UIApplication.shared.connectedScenes.compactMap({
                        ($0 as? UIWindowScene)?.keyWindow
                    }).first {
                        printer.present(
                            from: CGRect(x: window.bounds.midX, y: window.bounds.midY, width: 1, height: 1), in: window,
                            animated: true)
                    }
                } catch { issue = error.localizedDescription }
            }
            .alert(epText("列印", "Print"), isPresented: Binding(get: { issue != nil }, set: { if !$0 { issue = nil } }))
            {
                Button("OK") { issue = nil }
            } message: {
                Text(issue ?? "")
            }
        }
    }
#endif

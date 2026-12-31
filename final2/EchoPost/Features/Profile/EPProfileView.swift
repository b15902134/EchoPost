import SwiftUI
import UniformTypeIdentifiers

struct EPProfileView: View {
    let store: EPStore
    let audio: EPAudio
    @State private var importing = false
    @State private var working = false
    @State private var message: String?
    @AppStorage("EchoPost.nickname") private var nickname = ""

    var body: some View {
        Form {
            Section {
                HStack(spacing: 16) {
                    Image(systemName: "envelope.badge.waveform").font(.largeTitle).foregroundStyle(EPStyle.green)
                    VStack(alignment: .leading, spacing: 5) {
                        Text(epText("明信片", "Postcards")).font(.system(.title3, design: .serif))
                        Text(String(localized: "有些回憶，值得再聽一次。", bundle: EPInterfaceLanguage.bundle)).font(.caption).foregroundStyle(EPStyle.muted)
                    }
                }.padding(.vertical, 10)
                TextField(String(localized: "寄件暱稱", bundle: EPInterfaceLanguage.bundle), text: $nickname)
                    .onChange(of: nickname) { _, value in if value.count > 20 { nickname = String(value.prefix(20)) } }
            }
            EPPrivacySettings()
            Section(String(localized: "收藏與備份", bundle: EPInterfaceLanguage.bundle)) {
                NavigationLink { EPCollectionBackup(store: store) } label: {
                    Label(epText("離線備份與還原", "Backup and restore"), systemImage: "externaldrive")
                }
                Button(String(localized: "匯入明信片檔案", bundle: EPInterfaceLanguage.bundle), systemImage: "square.and.arrow.down") { importing = true }.disabled(working)
                Text(String(localized: "作品保存在這台裝置。從收藏打開作品，點右上角「⋯」匯出完整明信片即可備份。", bundle: EPInterfaceLanguage.bundle)).font(.caption)
            }
            Section {
                NavigationLink(String(localized: "素材來源與授權", bundle: EPInterfaceLanguage.bundle)) { EPAssetCreditsView() }
            }
            if working { ProgressView(String(localized: "正在處理…", bundle: EPInterfaceLanguage.bundle)) }
            if let message { Section { Text(message).font(.callout) } }
            if let error = store.error { Section { Text(error).foregroundStyle(.red) } }
        }
        .scrollContentBackground(.hidden).background(EPStyle.paper)
        .navigationTitle(String(localized: "設定與備份", bundle: EPInterfaceLanguage.bundle))
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            Task {
                working = true
                defer { working = false }
                do {
                    let url = try result.get()
                    let access = url.startAccessingSecurityScopedResource()
                    defer { if access { url.stopAccessingSecurityScopedResource() } }
                    let values = try url.resourceValues(forKeys: [.fileSizeKey])
                    guard (values.fileSize ?? Int.max) <= 6_000_000 else { throw EPFailure.message(String(localized: "明信片檔案超過 6 MB。", bundle: EPInterfaceLanguage.bundle)) }
                    let archive = try EPJSON.decoder().decode(EPArchive.self, from: Data(contentsOf: url))
                    guard archive.format == "EchoPost", archive.version == 1,
                          let data = Data(base64Encoded: archive.audio), data.count <= 2_000_000 else { throw EPFailure.message(String(localized: "這不是可用的 EchoPost 明信片檔案。", bundle: EPInterfaceLanguage.bundle)) }
                    var card = archive.card
                    card.audioFile = nil
                    card.imageFile = nil
                    if !data.isEmpty {
                        let temporary = store.newMediaURL(extension: data.prefix(4) == Data("RIFF".utf8) ? "wav" : "m4a")
                        try data.write(to: temporary, options: .atomic)
                        defer { try? FileManager.default.removeItem(at: temporary) }
                        let destination = store.newMediaURL(extension: "m4a")
                        card.duration = try await audio.importAudio(from: temporary, to: destination)
                        card.audioFile = destination.lastPathComponent
                        if card.validatedArtworkSamples == nil { card.waveform = try await EPAudioAnalysis.waveform(from: destination) }
                    }
                    card.id = UUID().uuidString; card.kind = .memory; card.isDemo = false
                    card.shareCode = nil; card.shareId = nil; card.versionId = nil; card.receiptId = nil
                    card.accountId = nil; card.deliveryStatus = ""; card.unlockAt = nil
                    card.latitude = nil; card.longitude = nil; card.privateCity = nil
                    if let encoded = archive.image, let image = Data(base64Encoded: encoded) {
                        let normalized = try EPImages.jpeg(image)
                        let imageURL = store.newMediaURL(extension: "jpg")
                        try normalized.write(to: imageURL, options: .atomic)
                        card.imageFile = imageURL.lastPathComponent
                    }
                    guard card.isReady else { throw EPFailure.message(String(localized: "明信片內容不完整。", bundle: EPInterfaceLanguage.bundle)) }
                    try store.save(card)
                    message = String(localized: "已匯入「\(card.displayTitle)」到私人回憶。", bundle: EPInterfaceLanguage.bundle)
                } catch { message = String(localized: "匯入未完成：\(error.localizedDescription)", bundle: EPInterfaceLanguage.bundle) }
            }
        }
    }

}

struct EPArchive: Codable {
    var format = "EchoPost"
    var version = 1
    var card: EPCard
    var audio: String
    var image: String?
}

struct EPArchiveDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data

    @MainActor init(card: EPCard, store: EPStore) throws {
        guard !card.isLocked, !card.needsMediaDownload else { throw EPFailure.message(String(localized: "請先開封並下載明信片。", bundle: EPInterfaceLanguage.bundle)) }
        var copy = card
        copy.widgetAllowed = nil
        copy.audioFile = nil; copy.imageFile = nil; copy.latitude = nil; copy.longitude = nil; copy.privateCity = nil
        copy.shareCode = nil; copy.shareId = nil; copy.receiptId = nil; copy.versionId = nil
        copy.accountId = nil; copy.deliveryStatus = ""; copy.unlockAt = nil
        let audio = try store.fileURL(card.audioFile).map { try Data(contentsOf: $0) } ?? Data()
        let image = try store.fileURL(card.imageFile).map { try Data(contentsOf: $0).base64EncodedString() }
        data = try EPJSON.encodeDocument(EPArchive(card: copy.preparedForWriting, audio: audio.base64EncodedString(), image: image))
    }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else { throw EPFailure.message(String(localized: "檔案無法讀取。", bundle: EPInterfaceLanguage.bundle)) }
        self.data = data
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}



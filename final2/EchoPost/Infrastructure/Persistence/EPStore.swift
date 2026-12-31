import Foundation
import SwiftData
import CryptoKit
import Observation

@Model
final class EPStoredCard {
    @Attribute(.unique) var id: String
    var payload: Data
    var createdAt: Date

    init(card: EPCard, encoded: Data) {
        id = card.id
        payload = encoded
        createdAt = card.createdAt
    }
}

@MainActor @Observable
final class EPStore {
    private(set) var cards: [EPCard] = []
    var error: String?
    @ObservationIgnored var onRemove: ((String) -> Void)?
    private var container: ModelContainer?
    private var context: ModelContext?
    let mediaRoot: URL

    init(inMemory: Bool = false, storageURL: URL? = nil) {
        if let storageURL {
            mediaRoot = storageURL.deletingLastPathComponent().appending(path: "Media")
        } else {
            mediaRoot = inMemory
                ? FileManager.default.temporaryDirectory.appending(path: "EchoPostChecks/" + UUID().uuidString)
                : URL.applicationSupportDirectory.appending(path: "EchoPost/Media")
        }
        do {
            try FileManager.default.createDirectory(at: mediaRoot, withIntermediateDirectories: true)
            let configuration = storageURL.map { ModelConfiguration(url: $0) }
                ?? ModelConfiguration(isStoredInMemoryOnly: inMemory, groupContainer: .none)
            let container = try ModelContainer(for: EPStoredCard.self, configurations: configuration)
            self.container = container
            let context = ModelContext(container)
            context.autosaveEnabled = false
            self.context = context
            let records = try context.fetch(FetchDescriptor<EPStoredCard>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)]))
            cards = try records.map { try EPJSON.decoder().decode(EPCard.self, from: $0.payload) }
        } catch {
            self.error = String(localized: "收藏庫暫時無法開啟，原始資料已保留。\(error.localizedDescription)", bundle: EPInterfaceLanguage.bundle)
            context = nil
        }
    }

    func fileURL(_ name: String?) -> URL? {
        guard let name, name == URL(fileURLWithPath: name).lastPathComponent,
              !name.contains(".."), !name.contains("/") else { return nil }
        return mediaRoot.appending(path: name)
    }

    func newMediaURL(extension ext: String) -> URL {
        mediaRoot.appending(path: UUID().uuidString + "." + ext)
    }

    func save(_ source: EPCard) throws {
        let card = source.preparedForWriting
        guard let context else { throw EPFailure.message(error ?? String(localized: "收藏庫無法使用。", bundle: EPInterfaceLanguage.bundle)) }
        let identifier = card.id
        let currentIndex = cards.firstIndex { $0.id == identifier }
        if let currentIndex {
            // A delayed editor callback must never turn a finished card back into a draft.
            guard card.kind != .draft || cards[currentIndex].kind == .draft else {
                throw EPFailure.message(epText("這張作品已完成，無法用草稿覆蓋。", "A draft cannot overwrite a finished postcard."))
            }
            if cards[currentIndex] == card { return }
        }
        let matches = try context.fetch(FetchDescriptor<EPStoredCard>(predicate: #Predicate { $0.id == identifier }))
        do {
            let data = try EPJSON.encodeDocument(card)
            if let record = matches.first { record.payload = data; record.createdAt = card.createdAt }
            else { context.insert(EPStoredCard(card: card, encoded: data)) }
            try context.save()
            if let currentIndex, cards[currentIndex].createdAt == card.createdAt {
                cards[currentIndex] = card
            } else {
                if let currentIndex { cards.remove(at: currentIndex) }
                let index = cards.firstIndex { $0.createdAt <= card.createdAt } ?? cards.endIndex
                cards.insert(card, at: index)
            }
            error = nil
        } catch {
            context.rollback()
            throw error
        }
    }

    /// Only consider files created by this editor. Other open editors may own
    /// unsaved files in the same directory, so never sweep the whole folder.
    func discardUnusedMedia(_ candidates: Set<String>) {
        guard context != nil, !candidates.isEmpty else { return }
        let retained = Set(cards.flatMap { [$0.imageFile, $0.audioFile].compactMap { $0 } })
        for name in candidates.subtracting(retained) {
            guard let url = fileURL(name), ["jpg", "m4a", "wav"].contains(url.pathExtension),
                  UUID(uuidString: url.deletingPathExtension().lastPathComponent) != nil,
                  let values = try? url.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey]),
                  values.isRegularFile == true, values.isSymbolicLink != true else { continue }
            try? FileManager.default.removeItem(at: url)
        }
    }

    func remove(_ card: EPCard) throws {
        try removeCards([card])
    }

    enum CollectionEdit {
        case favorite(Bool)
        case category(String)
    }

    func updateCollection(ids: Set<String>, edit: CollectionEdit) throws {
        guard !ids.isEmpty else { return }
        guard let context else { throw CocoaError(.fileWriteUnknown) }
        let invalid = EPFailure.message(epText("收藏已變更，請重新選取。", "The collection changed. Select the postcards again."))
        var updates: [String: EPCard] = [:]
        for var card in cards where ids.contains(card.id) {
            guard !card.isDemo, [.memory, .draft, .capsule].contains(card.kind) else { throw invalid }
            switch edit {
            case .favorite(let value): card.favorite = value
            case .category(let value):
                guard EPCard.categories.contains(value) else { throw invalid }
                card.category = value
            }
            updates[card.id] = card
        }
        guard updates.count == ids.count else { throw invalid }

        // Fetch in bounded groups, but commit the entire selection only once.
        let keys = Array(ids)
        do {
            for offset in stride(from: 0, to: keys.count, by: 200) {
                let batch = Array(keys[offset..<min(offset + 200, keys.count)])
                let records = try context.fetch(FetchDescriptor<EPStoredCard>(
                    predicate: #Predicate { batch.contains($0.id) }
                ))
                guard records.count == batch.count else { throw invalid }
                for record in records {
                    guard let updated = updates[record.id] else { throw invalid }
                    record.payload = try EPJSON.encodeDocument(updated)
                }
            }
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
        cards = cards.map { updates[$0.id] ?? $0 }
    }

    func deleteLocalCollection(ids: Set<String>) throws {
        let targets = cards.filter { ids.contains($0.id) && [.draft, .memory, .capsule].contains($0.kind) && !$0.isDemo }
        guard targets.count == ids.count else {
            throw EPFailure.message(String(localized: "收藏清單已變更，請重新選取。", bundle: EPInterfaceLanguage.bundle))
        }
        try removeCards(targets)
    }

    private func removeCards(_ targets: [EPCard]) throws {
        guard !targets.isEmpty else { return }
        guard let context else { throw EPFailure.message(error ?? String(localized: "收藏庫無法使用。", bundle: EPInterfaceLanguage.bundle)) }
        let identifiers = targets.map(\.id)
        let records = try context.fetch(FetchDescriptor<EPStoredCard>(
            predicate: #Predicate { identifiers.contains($0.id) }
        ))
        for record in records { context.delete(record) }
        do { try context.save() } catch { context.rollback(); throw error }

        // Remove media only after the whole batch commits and all shared references are known.
        let removed = Set(identifiers)
        cards.removeAll { removed.contains($0.id) }
        for id in removed { onRemove?(id) }
        let retained = Set(cards.flatMap { [$0.audioFile, $0.imageFile].compactMap { $0 } })
        let files = Set(targets.flatMap { [$0.audioFile, $0.imageFile].compactMap { $0 } })
        for name in files.subtracting(retained) {
            if let url = fileURL(name) { try? FileManager.default.removeItem(at: url) }
        }
    }

    func removeAccountData(_ accountId: String) throws {
        let owned = cards.filter { $0.accountId == accountId }
        for card in owned { try remove(card) }
    }

    func toggleFavorite(_ card: EPCard) throws {
        var copy = card
        copy.favorite.toggle()
        try save(copy)
    }
}


extension EPStore: EPCardRepository {}

private struct EPBackupRecord: Codable {
    var card: EPCard
    var cover: Data?
    var audio: Data?
}

extension EPStore {
    // Each binary property list is length-prefixed so only one card's media is buffered.
    private static let legacySignature = Data("EchoPostBackup/1\n".utf8)
    private static let signature = Data("EchoPostBackup/2\n".utf8)
    private static let recordLimit = 64 * 1024 * 1024

    struct BackupProgress {
        var fraction = 0.0
        var processed = 0
        var skipped = 0
    }

    var backupCards: [EPCard] {
        cards.filter { !$0.isDemo && [.memory, .draft, .capsule].contains($0.kind) }
    }

    func makeBackup(progress: (BackupProgress) -> Void = { _ in }) async throws -> URL {
        try Task.checkCancellation()
        guard context != nil else { throw CocoaError(.fileReadUnknown) }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".epbackup")
        try Self.signature.write(to: url, options: .atomic)
        do {
            let handle = try FileHandle(forWritingTo: url)
            defer { try? handle.close() }
            try handle.seekToEnd()
            var checksum = SHA256()
            let encoder = PropertyListEncoder()
            encoder.outputFormat = .binary
            func media(_ name: String?) throws -> Data? {
                guard let name else { return nil }
                guard let file = fileURL(name) else { throw CocoaError(.fileReadCorruptFile) }
                return try Data(contentsOf: file, options: .mappedIfSafe)
            }
            let snapshot = backupCards
            for (index, card) in snapshot.enumerated() {
                try Task.checkCancellation()
                let record = try EPBackupRecord(card: card, cover: media(card.imageFile), audio: media(card.audioFile))
                let bytes = try encoder.encode(record)
                guard bytes.count <= Self.recordLimit else { throw CocoaError(.fileReadTooLarge) }
                let header = Data(String(format: "%08X", bytes.count).utf8)
                checksum.update(data: header)
                checksum.update(data: bytes)
                try handle.write(contentsOf: header)
                try handle.write(contentsOf: bytes)
                progress(BackupProgress(fraction: Double(index + 1) / Double(snapshot.count + 1), processed: index + 1))
                await Task.yield()
            }
            try Task.checkCancellation()
            try handle.write(contentsOf: Data("00000000".utf8))
            try handle.write(contentsOf: Data(checksum.finalize()))
            try handle.synchronize()
            try Task.checkCancellation()
            progress(BackupProgress(fraction: 1, processed: snapshot.count))
            return url
        } catch {
            try? FileManager.default.removeItem(at: url)
            throw error
        }
    }

    func restoreBackup(_ url: URL, progress: (BackupProgress) -> Void = { _ in }) async throws -> Int {
        try Task.checkCancellation()
        guard let context else { throw CocoaError(.fileReadUnknown) }
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        let invalid = CocoaError(.fileReadCorruptFile)
        let length = try handle.seekToEnd()
        guard length > 0 else { throw invalid }
        try handle.seek(toOffset: 0)
        var processed = 0
        var skipped = 0
        let signature = try handle.read(upToCount: Self.signature.count)
        guard signature == Self.signature || signature == Self.legacySignature else { throw invalid }
        let checksummed = signature == Self.signature
        var checksum = SHA256()
        var ids = Set(cards.map(\.id))
        var staged: [EPCard] = []
        var files: [URL] = []
        defer { for file in files { try? FileManager.default.removeItem(at: file) } }
        func write(_ data: Data?, ext: String) throws -> String? {
            guard let data else { return nil }
            let destination = newMediaURL(extension: ext)
            files.append(destination)
            try data.write(to: destination, options: .atomic)
            return destination.lastPathComponent
        }
        while true {
            try Task.checkCancellation()
            guard let header = try handle.read(upToCount: 8), header.count == 8,
                  let size = Int(String(decoding: header, as: UTF8.self), radix: 16),
                  (0...Self.recordLimit).contains(size) else { throw invalid }
            if size == 0 {
                guard header == Data("00000000".utf8) else { throw invalid }
                if checksummed {
                    let expected = Data(checksum.finalize())
                    guard try handle.read(upToCount: expected.count) == expected else { throw invalid }
                }
                guard try handle.read(upToCount: 1)?.isEmpty != false else { throw invalid }
                break
            }
            guard let data = try handle.read(upToCount: size), data.count == size else { throw invalid }
            if checksummed {
                checksum.update(data: header)
                checksum.update(data: data)
            }
            let record = try PropertyListDecoder().decode(EPBackupRecord.self, from: data)
            var card = record.card
            guard !card.id.isEmpty, card.id.count <= 128, !card.isDemo,
                  [.draft, .memory, .capsule].contains(card.kind),
                  (card.design?.isValid ?? true), (card.albumPhotos?.count ?? 0) < EPCard.photoLimit,
                  (card.latitude.map { (-90...90).contains($0) } ?? true),
                  (card.longitude.map { (-180...180).contains($0) } ?? true),
                  (card.audioFile == nil) == (record.audio == nil),
                  (card.imageFile == nil) == (record.cover == nil),
                  card.duration.isFinite, (0...61).contains(card.duration),
                  card.kind == .draft || card.isReady else { throw invalid }
            processed += 1
            let fraction = min(0.99, Double(try handle.offset()) / Double(length))
            guard ids.insert(card.id).inserted else {
                skipped += 1
                progress(BackupProgress(fraction: fraction, processed: processed, skipped: skipped))
                await Task.yield()
                continue
            }
            card.imageFile = try write(record.cover, ext: "jpg")
            card.audioFile = try write(record.audio, ext: record.audio?.starts(with: "RIFF".utf8) == true ? "wav" : "m4a")
            card.accountId = nil
            card.shareId = nil
            card.shareCode = nil
            card.versionId = nil
            staged.append(card)
            progress(BackupProgress(fraction: fraction, processed: processed, skipped: skipped))
            await Task.yield()
        }
        try Task.checkCancellation()
        // Commit only after the end marker and every record have been checked.
        guard Set(cards.map(\.id)).isDisjoint(with: staged.map(\.id)) else { throw invalid }
        do {
            for card in staged {
                try Task.checkCancellation()
                context.insert(EPStoredCard(card: card, encoded: try EPJSON.encodeDocument(card)))
            }
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
        files.removeAll()
        cards = (cards + staged).sorted { $0.createdAt > $1.createdAt }
        progress(BackupProgress(fraction: 1, processed: processed, skipped: skipped))
        return staged.count
    }
}

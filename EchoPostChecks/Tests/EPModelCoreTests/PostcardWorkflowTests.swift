import Foundation
import Testing
@testable import EPModelCore

struct PostcardWorkflowTests {
    @Test func shareRequiresMatchingOffice() {
        let code = "EP-7K2M-9XQ4-T6"
        let message = "EchoPost\n" + code + "\nhttps://example.org/exec"
        #expect(EPCode.sharedCode(message, endpoint: "https://example.org/exec") == code)
        #expect(EPCode.sharedCode(message, endpoint: "https://other.example/exec") == nil)
        #expect(EPCode.scannedCode(message) == nil)
        #expect(EPCode.sharedCode("7k2m9xq4t6", endpoint: "") == code)
    }

    @Test func zoomToFitRecenters() {
        var viewport = EPEditorViewport()
        viewport.zoom(2)
        viewport.pan(x: 100, y: -70)
        viewport.zoom(1)
        #expect(viewport == EPEditorViewport())
    }

    @MainActor @Test func replacingPhotoHasItsOwnUndoStep() {
        let session = EPEditorSession()
        let original = EPCard()
        var titled = original
        titled.title = "First"
        var photo = titled
        photo.imageFile = "first.jpg"
        let time = Date.now
        session.record(old: original, new: titled, now: time)
        session.record(old: titled, new: photo, now: time.addingTimeInterval(0.1))
        #expect(session.undo(current: photo) == titled)
    }
}

@MainActor
struct OfflineBackupTests {
    @Test func restoresWithoutOverwritingOrDuplicating() async throws {
        let source = EPStore(inMemory: true)
        let target = EPStore(inMemory: true)
        defer {
            try? FileManager.default.removeItem(at: source.mediaRoot)
            try? FileManager.default.removeItem(at: target.mediaRoot)
        }
        var card = EPCard()
        card.kind = .capsule
        card.title = "Future"
        card.unlockAt = Date.now.addingTimeInterval(3600)
        card.latitude = 25
        card.longitude = 121
        let url = source.newMediaURL(extension: "jpg")
        try Data([1,2,3]).write(to: url)
        card.imageFile = url.lastPathComponent
        card.usePhotoStamp = true
        try source.save(card)
        try source.save(EPCard())
        let file = try await source.makeBackup()
        defer { try? FileManager.default.removeItem(at: file) }
        let first = try await target.restoreBackup(file)
        #expect(first == 2)
        var copy = try #require(target.cards.first { $0.id == card.id })
        #expect(copy.isLocked && copy.usePhotoStamp == true && copy.latitude == 25)
        #expect(copy.imageFile != card.imageFile)
        let image = try #require(target.fileURL(copy.imageFile))
        #expect(try Data(contentsOf: image) == Data([1,2,3]))
        copy.title = "Local"
        try target.save(copy)
        let second = try await target.restoreBackup(file)
        #expect(second == 0)
        #expect(target.cards.contains { $0.title == "Local" })
    }

    @Test func incompleteBackupIsAtomic() async throws {
        let source = EPStore(inMemory: true)
        let target = EPStore(inMemory: true)
        defer {
            try? FileManager.default.removeItem(at: source.mediaRoot)
            try? FileManager.default.removeItem(at: target.mediaRoot)
        }
        try source.save(EPCard())
        let file = try await source.makeBackup()
        defer { try? FileManager.default.removeItem(at: file) }
        try Data(contentsOf: file).dropLast(3).write(to: file)
        await #expect(throws: (any Error).self) { try await target.restoreBackup(file) }
        #expect(target.cards.isEmpty)
    }

    @Test func checksumDetectsEditedPayloadAndLegacyBackupStillRestores() async throws {
        let source = EPStore(inMemory: true)
        let target = EPStore(inMemory: true)
        defer {
            try? FileManager.default.removeItem(at: source.mediaRoot)
            try? FileManager.default.removeItem(at: target.mediaRoot)
        }
        var card = EPCard()
        card.title = "BackupFixture"
        try source.save(card)
        let file = try await source.makeBackup()
        defer { try? FileManager.default.removeItem(at: file) }
        let original = try Data(contentsOf: file)
        var changed = original
        let range = try #require(changed.range(of: Data(card.title.utf8)))
        changed[range.lowerBound] = 65
        try changed.write(to: file)
        await #expect(throws: (any Error).self) { try await target.restoreBackup(file) }
        #expect(target.cards.isEmpty)

        let legacyHeader = Data("EchoPostBackup/1\n".utf8)
        let oldFile = legacyHeader + original.dropFirst(legacyHeader.count).dropLast(32)
        try oldFile.write(to: file)
        let count = try await target.restoreBackup(file)
        #expect(count == 1)
        #expect(target.cards.first?.title == card.title)
    }

    @Test func unreadLettersAreSealed() {
        var card = EPCard()
        card.kind = .memory
        card.receiptId = "google-example"
        #expect(card.isLocked)
        #expect(!EPDailyMemory.eligible(card, uid: nil))
        card.openedAt = .now
        #expect(!card.isLocked)
    }
}

struct SoundEditingTests {
    @Test func editCreatesPlayableCopyAndKeepsSource() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let original = EPDemoSound.make(rain: true)
        let input = folder.appending(path: "source.wav")
        let output = folder.appending(path: "edited.m4a")
        try original.write(to: input)
        let inspection = try await EPSoundEdit.render(source: input, destination: output, start: 1,
            end: 4, gain: 0.75, gate: true, fade: true)
        #expect(abs(inspection.duration - 3) < 0.1)
        #expect(!inspection.waveform.isEmpty)
        #expect(try Data(contentsOf: input) == original)
    }
}

@MainActor
struct DraftSafetyTests {
    @Test func capsuleDraftReopensWithChosenTimeAndRejectsLateAutosave() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let url = root.appending(path: "draft.store")
        var draft = EPCard()
        draft.title = "Future"
        draft.unlockAt = Date(timeIntervalSince1970: 2_000_000_000)
        do {
            let store = EPStore(storageURL: url)
            try store.save(draft)
        }
        let reopened = EPStore(storageURL: url)
        #expect(reopened.cards.first?.unlockAt == draft.unlockAt)
        #expect(!draft.isLocked)
        var finished = draft
        finished.kind = .capsule
        try reopened.save(finished)
        #expect(throws: EPFailure.self) { try reopened.save(draft) }
        #expect(reopened.cards.first?.kind == .capsule)
    }

    @Test func rapidAlbumChangesUndoIndividually() {
        var original = EPCard()
        original.imageFile = "cover.jpg"
        var first = original
        first.albumPhotos = [Data([1])]
        var second = first
        second.albumPhotos?.append(Data([2]))
        let editor = EPEditorSession()
        let time = Date.now
        editor.record(old: original, new: first, now: time)
        editor.record(old: first, new: second, now: time)
        #expect(editor.undo(current: second) == first)
        #expect(editor.undo(current: first) == original)
    }

    @Test func waveformAnalysisDoesNotEraseRedo() {
        let editor = EPEditorSession()
        let initial = EPCard()
        var edited = initial
        edited.title = "Keep this"
        editor.record(old: initial, new: edited)
        _ = editor.undo(current: edited)
        editor.record(old: edited, new: initial)
        var analyzed = initial
        analyzed.waveform = [0.2, 0.5]
        editor.record(old: initial, new: analyzed)
        #expect(editor.past.isEmpty)
        #expect(editor.redo(current: analyzed) == edited)
    }
}

@MainActor
struct EditorMediaTests {
    @Test func cleanupOnlyRemovesUnusedSessionFiles() throws {
        let store = EPStore(inMemory: true)
        defer { try? FileManager.default.removeItem(at: store.mediaRoot) }
        let obsolete = store.newMediaURL(extension: "m4a")
        let cover = store.newMediaURL(extension: "jpg")
        let shared = store.newMediaURL(extension: "wav")
        let otherSession = store.newMediaURL(extension: "jpg")
        let unknown = store.mediaRoot.appending(path: "not-an-editor-file.jpg")
        for file in [obsolete, cover, shared, otherSession, unknown] {
            try Data([1, 2, 3]).write(to: file)
        }
        var draft = EPCard()
        draft.imageFile = cover.lastPathComponent
        try store.save(draft)
        var memory = EPCard()
        memory.kind = .memory
        memory.title = "Shared recording"
        memory.audioFile = shared.lastPathComponent
        memory.duration = 2
        try store.save(memory)
        let candidates: Set<String> = [obsolete.lastPathComponent, cover.lastPathComponent,
                                       shared.lastPathComponent, unknown.lastPathComponent, "../outside.jpg"]
        store.discardUnusedMedia(candidates)
        store.discardUnusedMedia(candidates)
        #expect(!FileManager.default.fileExists(atPath: obsolete.path))
        for file in [cover, shared, otherSession, unknown] {
            #expect(FileManager.default.fileExists(atPath: file.path))
        }
    }
}

@MainActor
struct BackupProgressTests {
    @Test func cancellingAfterFirstPhotoRollsBackStagedFiles() async throws {
        let source = EPStore(inMemory: true)
        let target = EPStore(inMemory: true)
        defer {
            try? FileManager.default.removeItem(at: source.mediaRoot)
            try? FileManager.default.removeItem(at: target.mediaRoot)
        }
        let original = EPCard()
        try target.save(original)
        for _ in 0..<2 {
            var card = EPCard()
            let photo = source.newMediaURL(extension: "jpg")
            try Data([1, 2, 3]).write(to: photo)
            card.imageFile = photo.lastPathComponent
            try source.save(card)
        }
        let file = try await source.makeBackup()
        defer { try? FileManager.default.removeItem(at: file) }
        let task = Task {
            try await target.restoreBackup(file) { state in
                if state.processed == 1 { withUnsafeCurrentTask { $0?.cancel() } }
            }
        }
        await #expect(throws: CancellationError.self) { try await task.value }
        #expect(target.cards == [original])
        let files = try FileManager.default.contentsOfDirectory(atPath: target.mediaRoot.path)
        #expect(files.isEmpty)
    }

    @Test func duplicateRestoreReportsProgressAndSkippedCount() async throws {
        let store = EPStore(inMemory: true)
        defer { try? FileManager.default.removeItem(at: store.mediaRoot) }
        try store.save(EPCard())
        try store.save(EPCard())
        var exported: [Double] = []
        let file = try await store.makeBackup { exported.append($0.fraction) }
        defer { try? FileManager.default.removeItem(at: file) }
        #expect(exported == exported.sorted())
        #expect(exported.last == 1)
        var report = EPStore.BackupProgress()
        let imported = try await store.restoreBackup(file) { report = $0 }
        #expect(imported == 0)
        #expect(report.fraction == 1 && report.processed == 2 && report.skipped == 2)
        #expect(store.cards.count == 2)
    }

    @Test func cancellationDuringExportDoesNotFinish() async throws {
        let store = EPStore(inMemory: true)
        defer { try? FileManager.default.removeItem(at: store.mediaRoot) }
        try store.save(EPCard())
        let task = Task {
            try await store.makeBackup { _ in withUnsafeCurrentTask { $0?.cancel() } }
        }
        await #expect(throws: CancellationError.self) { try await task.value }
    }
}

@MainActor
struct CollectionEditTests {
    @Test func organizationPersistsAndLeavesOtherCardsAlone() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let url = root.appending(path: "cards.store")
        var first = EPCard()
        first.kind = .memory
        first.title = "One"
        var second = EPCard()
        second.kind = .capsule
        second.unlockAt = Date(timeIntervalSince1970: 2_000_000_000)
        let other = EPCard()
        let ids: Set<String> = [first.id, second.id]
        do {
            let store = EPStore(storageURL: url)
            for card in [first, second, other] { try store.save(card) }
            try store.updateCollection(ids: ids, edit: .favorite(true))
            try store.updateCollection(ids: ids, edit: .category("旅行"))
        }
        let reopened = EPStore(storageURL: url)
        #expect(reopened.cards.count == 3)
        #expect(reopened.cards.filter { ids.contains($0.id) }.allSatisfy { $0.favorite && $0.category == "旅行" })
        #expect(reopened.cards.first { $0.id == second.id }?.isLocked == true)
        #expect(reopened.cards.first { $0.id == other.id }?.category == other.category)
        try reopened.updateCollection(ids: ids, edit: .favorite(false))
        #expect(!reopened.cards.contains { $0.favorite })
    }

    @Test func invalidSelectionCannotPartiallyChangeCollection() throws {
        let store = EPStore(inMemory: true)
        defer { try? FileManager.default.removeItem(at: store.mediaRoot) }
        let draft = EPCard()
        var demo = EPCard()
        demo.isDemo = true
        try store.save(draft)
        try store.save(demo)
        for id in [demo.id, "missing"] {
            #expect(throws: EPFailure.self) {
                try store.updateCollection(ids: [draft.id, id], edit: .favorite(true))
            }
        }
        #expect(throws: EPFailure.self) {
            try store.updateCollection(ids: [draft.id], edit: .category("invalid"))
        }
        #expect(store.cards.contains(draft))
    }
}

struct CollectionSearchTests {
    @Test func multipleTermsAcrossFields() {
        var card = EPCard()
        card.title = "Ｃａｆé"
        card.privateCity = "臺南市"
        card.sender = "Sam"
        card.category = "旅行"
        #expect(EPCollectionSearch(" 台南　cafe  SAM ").matches(card))
        #expect(EPCollectionSearch("travel cafe").matches(card, categoryLabel: "Travel"))
        #expect(!EPCollectionSearch("台南 台北").matches(card))
        #expect(EPCollectionSearch("  ").matches(card))
    }

    @Test func datesAndSealedPrivacy() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .current
        var card = EPCard()
        card.createdAt = Date(timeIntervalSince1970: 0)
        card.title = "Letter"
        card.message = "Private"
        card.place = "Kyoto"
        #expect(EPCollectionSearch("1970-01 Kyoto", calendar: calendar).matches(card))
        #expect(EPCollectionSearch("1970年1月1日", calendar: calendar).matches(card))
        card.kind = .capsule
        card.unlockAt = .distantFuture
        #expect(EPCollectionSearch("letter").matches(card))
        #expect(!EPCollectionSearch("Private").matches(card))
        #expect(!EPCollectionSearch("Kyoto").matches(card))
        card.kind = .memory
        card.receiptId = "google-demo"
        #expect(!EPCollectionSearch("Private").matches(card))
    }
}

import Foundation
import Testing
@testable import EPModelCore

@Suite(.serialized) @MainActor
struct LibraryTests {
    @Test func aCodeBeginningWithEPKeepsItsOwnCharacters() {
        #expect(EPCode.normalize("EP23456789") == "EP23456789")
        #expect(EPCode.normalize("ep-ep23-4567-89") == "EP23456789")
        #expect(EPCode.normalize(" ep-7k2m-9xq4-t6 ") == "7K2M9XQ4T6")
    }

    private func card(_ store: EPStore) throws -> EPCard {
        var card = EPCard()
        card.title = "今天的聲音"
        card.kind = .memory
        card.duration = 3
        let url = store.newMediaURL(extension: "wav")
        try Data("persistence fixture, not playable audio".utf8).write(to: url)
        card.audioFile = url.lastPathComponent
        return card
    }

    @Test func privateMemoryRemainsPrivateAfterReopeningStore() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let url = root.appending(path: "collection.store")
        let saved: EPCard
        do {
            let firstStore = EPStore(storageURL: url)
            saved = try card(firstStore)
            try firstStore.save(saved)
        }
        let reopened = EPStore(storageURL: url)
        #expect(reopened.error == nil)
        #expect(reopened.cards.count == 1)
        #expect(reopened.cards.first?.kind == .memory)
        #expect(reopened.cards.first?.audioFile == saved.audioFile)
    }

    @Test func editingOriginalDoesNotChangeSentSnapshot() throws {
        let store = EPStore(inMemory: true)
        var original = try card(store)
        try store.save(original)
        var sent = original
        sent.id = UUID().uuidString
        sent.kind = .sent
        try store.save(sent)
        original.title = "新的文字"
        try store.save(original)
        #expect(store.cards.count == 2)
        #expect(store.cards.first(where: { $0.id == sent.id })?.title == "今天的聲音")
    }

    @Test func deletingOneReferenceDoesNotRemoveAnotherCardsMedia() throws {
        let store = EPStore(inMemory: true)
        let original = try card(store)
        var copy = original
        copy.id = UUID().uuidString
        try store.save(original)
        try store.save(copy)
        let file = try #require(store.fileURL(original.audioFile))
        try store.remove(original)
        #expect(FileManager.default.fileExists(atPath: file.path))
        try store.remove(copy)
        #expect(!FileManager.default.fileExists(atPath: file.path))
    }

    @Test func savingSameIdentityUpdatesInsteadOfDuplicating() throws {
        let store = EPStore(inMemory: true)
        var draft = try card(store)
        draft.kind = .draft
        try store.save(draft)
        draft.kind = .capsule
        draft.unlockAt = .now.addingTimeInterval(3600)
        try store.save(draft)
        #expect(store.cards.count == 1)
        #expect(store.cards.first?.kind == .capsule)
        #expect(store.cards.first?.isLocked == true)
    }

    @Test func filesStayInsideCollectionDirectory() {
        let store = EPStore(inMemory: true)
        #expect(store.fileURL("../outside.m4a") == nil)
        #expect(store.fileURL("/etc/passwd") == nil)
        #expect(store.fileURL("safe.m4a")?.deletingLastPathComponent().path == store.mediaRoot.path)
    }

    @Test func invalidRecordingDurationCannotBePublished() {
        var value = EPCard()
        value.title = "回憶"
        value.audioFile = "sound.m4a"
        for duration in [Double.nan, .infinity, -1, 0, 61] {
            value.duration = duration
            #expect(!value.isReady)
        }
        value.duration = 5
        #expect(value.isReady)
    }

    @Test func accountCleanupKeepsPrivateMemoriesAndOtherAccounts() throws {
        let store = EPStore(inMemory: true)
        let memory = try card(store)
        var received = memory
        received.id = UUID().uuidString
        received.kind = .received
        received.accountId = "removed-account"
        var other = received
        other.id = UUID().uuidString
        other.accountId = "other-account"
        try store.save(memory)
        try store.save(received)
        try store.save(other)
        try store.removeAccountData("removed-account")
        #expect(store.cards.count == 2)
        #expect(store.cards.contains(where: { $0.id == memory.id }))
        #expect(store.cards.contains(where: { $0.id == other.id }))
        #expect(!store.cards.contains(where: { $0.accountId == "removed-account" }))
        let url = try #require(store.fileURL(memory.audioFile))
        #expect(FileManager.default.fileExists(atPath: url.path))
    }
}

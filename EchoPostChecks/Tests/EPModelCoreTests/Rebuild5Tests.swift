import Foundation
import Testing
@testable import EPModelCore

@MainActor private final class MemoryRepository: EPCardRepository {
    var cards: [EPCard] = []
    func save(_ card: EPCard) throws {
        cards.removeAll { $0.id == card.id }; cards.append(card)
    }
    func remove(_ card: EPCard) throws { cards.removeAll { $0.id == card.id } }
    func fileURL(_ name: String?) -> URL? { nil }
    func newMediaURL(extension ext: String) -> URL { URL(fileURLWithPath: "/tmp/" + UUID().uuidString + "." + ext) }
}
@Suite @MainActor struct Rebuild5Tests {
    private func readyCard() -> EPCard {
        var card = EPCard(); card.title = "A real moment"; card.sender = "Me"
        card.audioFile = "recording.m4a"; card.duration = 12
        return card
    }
    @Test func savingAgainUpdatesOneLocalMemoryWithoutIssuingACode() async throws {
        let repo = MemoryRepository()
        let coordinator = EPDeliveryCoordinator(repository: repo)
        var card = readyCard()
        _ = try await coordinator.complete(card, choice: .privateMemory, unlockAt: .now)
        card.title = "Edited"
        let result = try await coordinator.complete(card, choice: .privateMemory, unlockAt: .now)
        #expect(repo.cards.count == 1)
        #expect(result.saved.id == card.id && result.saved.title == "Edited")
        #expect(result.saved.shareCode == nil && result.saved.accountId == nil)
    }

    @Test func capsuleKeepsUnlockDateWithoutIssuingACode() async throws {
        let repo = MemoryRepository()
        let unlock = Date.now.addingTimeInterval(3600)
        let result = try await EPDeliveryCoordinator(repository: repo).complete(readyCard(), choice: .future, unlockAt: unlock)
        #expect(result.saved.kind == .capsule && result.saved.unlockAt == unlock)
        #expect(result.saved.shareCode == nil)
    }

    @Test func privateCollectionRequiresNoCloudAccountAndIncompleteCardsAreRejected() async throws {
        let repo = MemoryRepository()
        let coordinator = EPDeliveryCoordinator(repository: repo)
        let outcome = try await coordinator.complete(readyCard(),choice:.privateMemory,unlockAt:.now)
        #expect(outcome.saved.kind == .memory && outcome.saved.unlockAt == nil)
        await #expect(throws: (any Error).self) { try await coordinator.complete(EPCard(),choice:.privateMemory,unlockAt:.now) }
        #expect(repo.cards.count == 1)
    }
    @Test func editorUndoRedoRestoresWholeDesignAndNewEditDiscardsRedo() throws {
        let session = EPEditorSession(); var a = readyCard(); let original = a
        a.title = "One"; session.record(old:original,new:a,now:Date(timeIntervalSince1970:1))
        var b = a; b.template = .everyday
        session.record(old:a,new:b,now:Date(timeIntervalSince1970:2))
        let undone = try #require(session.undo(current:b)); #expect(undone == a)
        session.record(old:b,new:undone)
        #expect(session.future.count == 1)
        let redone = try #require(session.redo(current:undone)); #expect(redone == b)
        session.record(old:undone,new:redone)
        let again = try #require(session.undo(current:redone)); session.record(old:redone,new:again)
        var changed = again; changed.message = "A new direction"
        session.record(old:again,new:changed,now:Date(timeIntervalSince1970:3))
        #expect(session.redo(current:changed) == nil)
    }
    @Test func viewportRejectsNonfiniteValuesAndRoutingReturnsToSelectedTab() {
        var viewport = EPEditorViewport(); viewport.zoom(.infinity); viewport.pan(x:.nan,y:900)
        #expect(viewport.scale == 1 && viewport.x == 0 && viewport.y == 400)
        viewport.reset(); #expect(viewport == EPEditorViewport())
        let router = EPAppRouter(); router.tab = .library; router.create(sender:"Me")
        if case .compose(let card) = router.screen { #expect(card.kind == .draft && card.sender == "Me") }
        else { Issue.record("Composer did not open") }
        router.close(); #expect(router.screen == .main && router.tab == .library)
    }
}

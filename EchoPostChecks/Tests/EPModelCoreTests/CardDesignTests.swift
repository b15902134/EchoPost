import Foundation
import Testing
@testable import EPModelCore

struct CardDesignTests {
    @Test func allTemplatePresetsRoundTrip() throws {
        #expect(EPTemplate.classics.count == 36)
        #expect(EPTemplate.allCases.count == 186)
        for template in EPTemplate.allCases {
            var card = EPCard()
            card.createdAt = Date(timeIntervalSince1970: 1_700_000_000)
            card.template = template
            card.design = .preset(for: template)
            card.design?.caption = "寄給遠方的你"
            card.design?.photoX = -0.5
            card.design?.showDate = false
            let copy = try EPJSON.decoder().decode(EPCard.self, from: EPJSON.encoder().encode(card))
            #expect(copy == card)
            #expect(copy.cardDesign.isValid)
        }
    }

    @Test func oldCardsWithoutDesignStillLoad() throws {
        let data = try EPJSON.encoder().encode(EPCard())
        var object = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        object.removeValue(forKey: "design")
        let restored = try EPJSON.decoder().decode(EPCard.self, from: JSONSerialization.data(withJSONObject: object))
        #expect(restored.design == nil)
        #expect(restored.cardDesign == .preset(for: .voyage))
    }

    @Test @MainActor func storedDesignSurvivesAndCopyDoesNotMutateOriginal() throws {
        let store = EPStore(inMemory: true)
        var card = EPCard()
        card.template = .ticket
        card.design = .preset(for: .ticket)
        card.design?.palette = .rose
        try store.save(card)
        var copy = card
        copy.id = UUID().uuidString
        copy.design?.caption = "另一封信"
        try store.save(copy)
        #expect(store.cards.first(where: { $0.id == card.id })?.cardDesign.caption == "")
        #expect(store.cards.first(where: { $0.id == copy.id })?.cardDesign.caption == "另一封信")
    }

    @Test func invalidPhotoOffsetsCannotBreakRendering() {
        var card = EPCard()
        card.design = EPCardDesign()
        card.design?.photoY = .infinity
        #expect(card.cardDesign == .preset(for: .voyage))
        #expect(card.design?.isValid == false)
    }
}

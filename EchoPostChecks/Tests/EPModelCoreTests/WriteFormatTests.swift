import Foundation
import Testing
@testable import EPModelCore

@MainActor
struct WriteFormatTests {
    @Test func reproduceInvalidAdjustment() throws {
        var card = EPCard()
        var design = card.cardDesign
        var options = design.studioOptions
        options.exposure = .nan
        design.studio = options
        card.design = design
        do {
            _ = try EPJSON.encoder().encode(card)
            Issue.record("Expected encoding failure")
        } catch EncodingError.invalidValue(_, let context) {
            #expect(context.codingPath.last?.stringValue == "exposure")
            print("Invalid exposure:", context.codingPath.map(\.stringValue))
        }
    }
}

extension WriteFormatTests {
    @Test func preserveArtworkWhileRepairingInvalidRenderingValues() throws {
        let store = EPStore(inMemory: true)
        var card = EPCard(title: "海邊")
        var design = card.cardDesign
        var studio = design.studioOptions
        studio.exposure = .nan
        studio.stampAngle = 18
        var layer = EPDesignLayer()
        layer.rotation = .infinity
        layer.text = "保留文字"
        studio.layers = [layer]
        design.studio = studio
        card.design = design
        try store.save(card)
        let saved = try #require(store.cards.first)
        #expect(saved.cardDesign.studioOptions.exposure == nil)
        #expect(saved.cardDesign.studioOptions.stampAngle == 18)
        #expect(saved.cardDesign.studioOptions.layers.first?.rotation == 0)
        #expect(saved.cardDesign.studioOptions.layers.first?.text == "保留文字")
        card.duration = .infinity
        do {
            try store.save(card)
            Issue.record("未拒絕無效時間")
        } catch {
            #expect(error.localizedDescription.contains("duration"))
        }
        #expect(store.cards.first == saved)
    }
}

extension WriteFormatTests {
    @Test func saveAndReopenEveryTemplateOnDisk() throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "Cards.store")
        let store = EPStore(storageURL: url)
        var expected = [String: EPCard]()
        for template in EPTemplate.allCases {
            var card = EPCard(title: "回憶 🎧・\(template.title)", message: "繁體中文\n聲音明信片")
            card.createdAt = Date(timeIntervalSince1970: 1_700_000_000)
            card.template = template
            card.design = .preset(for: template)
            try store.save(card)
            card.albumPhotos = [Data(repeating: 42, count: 4096)]
            card.albumCrops = [EPPhotoCrop()]
            card.waveform = [0.2, 0.8, 0.1]
            try store.save(card)
            expected[card.id] = card
        }
        let reopened = EPStore(storageURL: url)
        #expect(reopened.error == nil)
        #expect(reopened.cards.count == expected.count)
        for card in reopened.cards {
            #expect(expected[card.id] == card)
        }
    }
}

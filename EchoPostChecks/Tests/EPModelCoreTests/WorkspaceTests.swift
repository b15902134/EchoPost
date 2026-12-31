import Testing
import Foundation
@testable import EPModelCore

@MainActor
struct WorkspaceTests {
    @Test func layersToolOpensListFromSelection() {
        let session = EPEditorSession()
        session.selectedLayer = "shape"
        session.open(.layers)
        #expect(session.selectedLayer == nil)
        #expect(session.inspectorVisible && session.tool == .layers)
    }
    @Test func layerCapsAndStyleValidation() {
        var options = EPStudioOptions()
        for _ in 0..<3 {
            var item = EPDesignLayer()
            item.kind = .photo
            item.image = Data([0, 1]).base64EncodedString()
            options.layers.append(item)
        }
        #expect(options.isValid)
        var fourth = EPDesignLayer()
        fourth.kind = .photo
        options.layers.append(fourth)
        #expect(!options.isValid)
        options.layers.removeLast()
        options.layers[0].outline = "zzzzzz"
        #expect(!options.isValid)
        options.layers[0].outline = "FFFEE0"
        options.warmth = 1.1
        #expect(!options.isValid)
        options.warmth = -0.7
        #expect(options.isValid)
    }
    @Test func editionPreservesLegacyAndEnablesSoundArt() {
        var card = EPCard()
        #expect(card.cardDesign.studioOptions.edition == nil)
        for template in EPTemplate.allCases {
            card.applyTemplate(template)
            #expect(card.design?.isValid == true)
            #expect(card.cardDesign.studioOptions.edition == 6)
        }
        for template in [EPTemplate.vinyl, .soundprint, .midnight, .dream, .gallery] {
            card.applyTemplate(template)
            #expect(card.cardDesign.showWaveform)
        }
    }
    @Test func exhibitUsesDecodedSamples() async throws {
        let store = EPStore(inMemory: true)
        defer { try? FileManager.default.removeItem(at: store.mediaRoot) }
        try await store.seedExamples()
        #expect(store.cards.count == 2)
        for card in store.cards {
            let source = try #require(store.fileURL(card.audioFile))
            let decoded = try await EPAudioAnalysis.waveform(from: source)
            #expect(decoded == card.validatedArtworkSamples)
        }
    }
    @Test func widgetPrivacyAndLegacyDefaults() throws {
        var card = EPCard()
        card.kind = .memory
        let old = try JSONEncoder().encode(card)
        let legacy = try JSONDecoder().decode(EPCard.self, from: old)
        #expect(legacy.canAppearInWidget(uid: nil))
        card.widgetAllowed = false
        #expect(!card.canAppearInWidget(uid: nil))
        card.widgetAllowed = true
        card.accountId = "one"
        #expect(!card.canAppearInWidget(uid: "two"))
        card.kind = .capsule
        card.unlockAt = .distantFuture
        #expect(!card.canAppearInWidget(uid: "one"))
    }
    @Test func thousandCardSearch() {
        let cards = (0..<1000).map { index in
            var card = EPCard()
            card.title = "Tainan \(index)"
            card.kind = .memory
            return card
        }
        let start = ContinuousClock.now
        let search = EPCollectionSearch("tainan 999")
        let results = cards.filter { search.matches($0) }
        print("EP6 search 1000", start.duration(to: .now))
        #expect(results.count == 1)
    }
    @Test func artworkArchiveRoundTrip() throws {
        for style in EPWaveStyle.allCases {
            var card = EPCard()
            var design = card.cardDesign
            var studio = design.studioOptions
            studio.wave = style
            design.studio = studio
            card.design = design
            card.waveform = (0..<120).map { Double($0) / 120 }
            let data = try EPJSON.encodeDocument(card)
            let copy = try EPJSON.decoder().decode(EPCard.self, from: data)
            #expect(copy.validatedArtworkSamples == card.waveform)
            #expect(copy.cardDesign.studioOptions.wave == style)
        }
    }
    @Test func groupMovesTogetherAndRespectsLocks() throws {
        var options = EPStudioOptions()
        var left = EPDesignLayer()
        left.groupID = UUID()
        left.x = 0.25
        var right = EPDesignLayer()
        right.x = 0.75
        right.groupID = left.groupID
        right.mirrored = true
        options.layers = [left, right]
        options.moveLayer(0, x: 0.9, y: 0.7)
        #expect(options.layers.map(\.x) == [0.5, 1])
        options.layers[1].locked = true
        let before = options
        options.moveLayer(0, x: 0, y: 0)
        #expect(options == before)
        let data = try JSONEncoder().encode(options)
        #expect(try JSONDecoder().decode(EPStudioOptions.self, from: data) == options)
    }
    @Test func artSamplesAreBounded() {
        var card = EPCard()
        #expect(card.widgetAllowed == nil)
        card.waveform = Array(repeating: 0.45, count: 120)
        #expect(card.validatedArtworkSamples == card.waveform)
        card.waveform[0] = .nan
        #expect(card.validatedArtworkSamples == nil)
        card.waveform = [1.1]
        #expect(card.validatedArtworkSamples == nil)
    }
    @Test func returnToPost() {
        let router = EPAppRouter()
        router.tab = .post
        router.create()
        router.close()
        #expect(router.tab == .post)
    }
    @Test func fullScreenCreationReturnsToOriginalTab() {
        let router = EPAppRouter()
        router.showLibrary()
        router.create(sender: "小安", guided: true)
        guard case .compose(let draft) = router.screen else { Issue.record("未開啟工作區"); return }
        #expect(router.guidedCardID == draft.id)
        router.close()
        #expect(router.screen == .main)
        #expect(router.tab == .library)
        #expect(router.guidedCardID == nil)
        router.open(draft)
        #expect(router.screen == .compose(draft))
    }

    @Test func toolbarAndContext() {
        let session = EPEditorSession()
        #expect(EPEditorTool.allCases.map(\.rawValue) == ["模板", "新增", "色彩", "調整", "圖層"])
        session.showBack = true
        session.inspect(.waveform)
        #expect(session.showBack && session.adjustSection == "音波")
        session.inspect(.typography)
        #expect(session.showBack && session.adjustSection == "排版")
        session.open(.adjust)
        #expect(session.adjustSection == "音波" && session.tool == .adjust)
        session.open(.add)
        #expect(!session.showBack)
        session.selectedLayer = "layer"
        #expect(session.tool == .add && session.selectedLayer == "layer")
        session.open(.color)
        #expect(session.selectedLayer == nil)
    }
}

struct StudioDocumentTests {
    @Test func optionalPropertiesAreBoundedAndPersisted() throws {
        var studio = EPStudioOptions()
        studio.headingSize = 28
        studio.exposure = -0.1
        studio.stampAngle = 15
        studio.stampScale = 1.3
        studio.waveColor = "243F35"
        studio.waveWeight = 1.5
        studio.photoOpacity = 0.7
        #expect(studio.isValid)
        let bytes = try EPJSON.encoder().encode(studio)
        #expect(try EPJSON.decoder().decode(EPStudioOptions.self, from: bytes) == studio)
        studio.stampAngle = 91
        #expect(!studio.isValid)
        studio.stampAngle = nil
        studio.photoOpacity = .nan
        #expect(!studio.isValid)
    }

    @Test func stagesUseOneContentDestination() {
        #expect(EPWorkspaceStage.allCases.map(\.destination) == [.photos, .studio, .preview])
        #expect([EPWorkspaceStep.templates, .sound, .photos, .writing].allSatisfy { $0.stage == .content })
    }
}

import Foundation
import Testing
@testable import EPModelCore

struct StudioV2Tests {
    @Test func customGradientRoundTripsAndRejectsMalformedColors() throws {
        var options = EPStudioOptions()
        options.gradientA = "F2EBDD"; options.gradientB = "537B8D"
        options.gradientC = "B66B60"; options.gradientAngle = 45
        #expect(options.isValid)
        let copy = try JSONDecoder().decode(EPStudioOptions.self, from: JSONEncoder().encode(options))
        #expect(copy == options)
        options.gradientA = "not-a-color"
        #expect(!options.isValid)
        options.gradientA = "F2EBDD"; options.gradientAngle = .infinity
        #expect(!options.isValid)
    }

    @Test func cataloguesAndVersionedLayersRoundTrip() throws {
        #expect(EPTemplate.classics.count == 36)
        #expect(EPTemplate.allCases.count == 186)
        #expect(EPPalette.allCases.count == 24)
        #expect(EPCardTypeface.allCases.count == 10)
        #expect(EPPhotoFilter.allCases.count == 12)
        #expect(EPStampMotif.allCases.count == 60)
        #expect(EPCardSticker.allCases.count == 80)
        #expect(EPWaveStyle.allCases.count == 12)
        var card = EPCard()
        card.template = .soundprint
        card.design = .preset(for: .soundprint)
        var layer = EPDesignLayer()
        layer.text = "有些回憶，值得再聽一次。"; layer.rotation = -15; layer.locked = true
        card.design?.studio?.layers = [layer]
        let data = try EPJSON.encoder().encode(card)
        let restored = try EPJSON.decoder().decode(EPCard.self, from: data)
        #expect(restored.cardDesign.studioOptions.layers == [layer])
        #expect(restored.cardDesign.studioOptions.version == 2)
        #expect(restored.cardDesign.studioOptions.assetVersion == 2)
    }

    @Test func legacyDesignWithoutStudioRemainsValid() throws {
        var design = EPCardDesign()
        design.palette = .ocean
        var object = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(design)) as? [String: Any])
        object.removeValue(forKey: "studio")
        let decoded = try JSONDecoder().decode(EPCardDesign.self, from: JSONSerialization.data(withJSONObject: object))
        #expect(decoded.studio == nil)
        #expect(decoded.palette == .ocean)
        #expect(decoded.studioOptions.layers.isEmpty)
        #expect(decoded.isValid)
    }

    @Test func invalidLayersAndAssetVersionsAreRejected() {
        var options = EPStudioOptions()
        options.version = 99
        #expect(!options.isValid)
        options = EPStudioOptions()
        var layer = EPDesignLayer(); layer.scale = .infinity
        options.layers = [layer]
        #expect(!options.isValid)
        layer.scale = 1
        options.layers = [layer, layer]
        #expect(!options.isValid)
        options.layers = (0..<13).map { _ in EPDesignLayer() }
        #expect(!options.isValid)
    }
}

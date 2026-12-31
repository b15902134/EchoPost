import Foundation
import Testing
@testable import EPModelCore

@Suite @MainActor
struct ArtEditorTests {
    @Test func legacyLayersRemainDecodableWithoutEditorFields() throws {
        let old = EPDesignLayer()
        let encoded = try JSONEncoder().encode(old)
        let json = try #require(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        #expect(json["fontSize"] == nil)
        let decoded = try JSONDecoder().decode(EPDesignLayer.self, from: encoded)
        #expect(decoded.isValid)
        #expect(decoded.fontSize == nil && decoded.shape == nil && decoded.fill == nil)
    }

    @Test func independentTypographyAndGeometrySurviveCardRoundTripAndRejectInvalidValues() throws {
        var text = EPDesignLayer()
        text.fontSize = 36; text.fontStyle = 1; text.ink = "8A4151"; text.fill = "F4E6C8"
        text.textAlign = 2; text.bold = true; text.shadow = true
        var shape = EPDesignLayer(); shape.kind = .sticker; shape.shape = 7; shape.ink = "B66B60"
        var card = EPCard(); var design = card.cardDesign; var options = design.studioOptions
        options.layers = [text, shape]; design.studio = options; card.design = design
        let copy = try JSONDecoder().decode(EPCard.self, from: JSONEncoder().encode(card))
        #expect(copy.cardDesign.studioOptions.layers == [text,shape])
        #expect(copy.cardDesign.isValid)
        text.fontSize = .infinity; #expect(!text.isValid)
        text.fontSize = 97; #expect(!text.isValid)
        text.fontSize = 36; text.ink = "#bad"; #expect(!text.isValid)
        text.ink = "AABBCC"; text.textAlign = 3; #expect(!text.isValid)
        shape.shape = 12; #expect(!shape.isValid)
    }
    @Test func photoStylesAndRatiosSurviveRoundTrip() throws {
        for style in 0..<12 {
            for ratio in 0..<5 {
                var options = EPStudioOptions(); options.photoStyle = style; options.photoRatio = ratio
                var layer = EPDesignLayer(); layer.kind = .photo; layer.photoStyle = style
                layer.image = Data([1,2,3]).base64EncodedString(); options.layers = [layer]
                #expect(options.isValid)
                let copy = try JSONDecoder().decode(EPStudioOptions.self, from: JSONEncoder().encode(options))
                #expect(copy.photoStyle == style && copy.photoRatio == ratio)
                #expect(copy.layers[0].photoStyle == style)
            }
        }
    }
    @Test func missingPhotoStylesRemainLegacyAndInvalidIndicesAreRejected() throws {
        var options = EPStudioOptions()
        let legacy = try JSONDecoder().decode(EPStudioOptions.self, from: JSONEncoder().encode(options))
        #expect(legacy.photoStyle == nil && legacy.photoRatio == nil)
        options.photoStyle = 12; #expect(!options.isValid)
        options.photoStyle = 0; options.photoRatio = 5; #expect(!options.isValid)
        var layer = EPDesignLayer(); layer.photoStyle = -1; #expect(!layer.isValid)
    }

}

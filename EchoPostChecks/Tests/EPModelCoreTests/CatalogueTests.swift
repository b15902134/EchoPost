import Testing
@testable import EPModelCore

struct CatalogueTests {
    @Test func allReleasedDesignsRemainDiscoverable() {
        let archive = EPTemplate.allCases.filter { $0.webArtwork != nil }
        let visible = EPTemplate.covers + EPTemplate.classics + EPTemplate.legacyCovers + archive
        #expect(Set(visible) == Set(EPTemplate.allCases))
        #expect(visible.count == Set(visible).count)
        #expect(Set(EPTemplate.covers.compactMap { $0.museumCover?.id }).count == 50)
        for style in EPMuseumCover.Layout.allCases {
            #expect(EPTemplate.covers.filter { $0.museumCover?.layout == style }.count == 5)
        }
    }
}

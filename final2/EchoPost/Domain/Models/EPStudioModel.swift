import Foundation

enum EPWaveStyle: String, Codable, CaseIterable, Identifiable {
    case bars, line, ring, dots, mountains, mirror, orbit, score, fingerprint, vinyl, stars, halo
    var id: String { rawValue }
    var title: String {
        switch self {
        case .fingerprint: epText("聲音指紋", "Fingerprint")
        case .vinyl: epText("黑膠", "Vinyl")
        case .stars: epText("星空", "Starlight")
        case .halo: epText("光環", "Halo")
        case .bars: String(localized: "柱狀", bundle: EPInterfaceLanguage.bundle); case .line: String(localized: "曲線", bundle: EPInterfaceLanguage.bundle); case .ring: String(localized: "圓環", bundle: EPInterfaceLanguage.bundle); case .dots: String(localized: "點陣", bundle: EPInterfaceLanguage.bundle)
        case .mountains: String(localized: "山脈", bundle: EPInterfaceLanguage.bundle); case .mirror: String(localized: "鏡像", bundle: EPInterfaceLanguage.bundle); case .orbit: String(localized: "軌道", bundle: EPInterfaceLanguage.bundle); case .score: String(localized: "樂譜", bundle: EPInterfaceLanguage.bundle)
        }
    }
}

enum EPLayerKind: String, Codable, CaseIterable { case text, sticker, photo }

struct EPDesignLayer: Codable, Equatable, Identifiable {
    var id = UUID().uuidString
    var kind = EPLayerKind.text
    var text = String(localized: "寫下一句話", bundle: EPInterfaceLanguage.bundle)
    var sticker = EPCardSticker.heart
    var image: String?
    var x = 0.5
    var y = 0.5
    var scale = 1.0
    var rotation = 0.0
    var width = 0.45
    var opacity = 1.0
    var groupID: UUID?
    var mirrored: Bool?
    var outline: String?
    var hidden = false
    var locked = false
    var fontSize: Double?
    var fontStyle: Int?
    var fontName: String?
    var ink: String?
    var fill: String?
    var textAlign: Int?
    var bold: Bool?
    var shadow: Bool?
    var shape: Int?
    var photoStyle: Int?

    private var styleIsValid: Bool {
        (fontSize.map { $0.isFinite && (8...96).contains($0) } ?? true) &&
        (fontStyle.map { (0...4).contains($0) } ?? true) &&
        (textAlign.map { (0...2).contains($0) } ?? true) &&
        (shape.map { (0...11).contains($0) } ?? true) &&
        (photoStyle.map { (0...11).contains($0) } ?? true) &&
        [ink, fill, outline].compactMap { $0 }.allSatisfy {
            $0.range(of: "^[0-9A-Fa-f]{6}$", options: .regularExpression) != nil
        }
    }

    var isValid: Bool {
        styleIsValid && id.count <= 64 && text.count <= 120 &&
        [x, y, scale, rotation, width, opacity].allSatisfy(\.isFinite) &&
        (0...1).contains(x) && (0...1).contains(y) &&
        (0.3...2.5).contains(scale) && (-180...180).contains(rotation) &&
        (0.15...0.9).contains(width) && (0...1).contains(opacity) &&
        (image.map { $0.count <= 170_000 && Data(base64Encoded: $0) != nil } ?? true)
    }
}

struct EPStudioOptions: Codable, Equatable {
    var version = 2
    var assetVersion = 1
    var wave = EPWaveStyle.bars
    var paper = 0
    var border = 0
    var envelope = 0
    var postmark = 0
    var stampVariant = 0
    // Optional additions preserve version 2 documents that predate these controls.
    var headingSize: Double?
    var stampScale: Double?
    var stampAngle: Double?
    var waveWeight: Double?
    var waveColor: String?
    var edition: Int?
    var warmth: Double?
    var exposure: Double?
    var photoOpacity: Double?
    var tracking = 0.0
    var lineSpacing = 5.0
    var grain = 0.08
    var layers: [EPDesignLayer] = []

    mutating func moveLayer(_ index: Int, x: Double, y: Double) {
        guard layers.indices.contains(index), !layers[index].locked, x.isFinite, y.isFinite else { return }
        let source = layers[index]
        let members = layers.indices.filter { $0 == index || (source.groupID != nil && layers[$0].groupID == source.groupID) }
        guard !members.contains(where: { layers[$0].locked }) else { return }
        var dx = x - source.x
        var dy = y - source.y
        for i in members {
            dx = min(1 - layers[i].x, max(-layers[i].x, dx))
            dy = min(1 - layers[i].y, max(-layers[i].y, dy))
        }
        for i in members { layers[i].x += dx; layers[i].y += dy }
    }
    var gradientA: String?
    var gradientB: String?
    var gradientC: String?
    var gradientAngle: Double?
    var photoStyle: Int?
    var photoRatio: Int?

    var isValid: Bool {
        (8...72).contains(headingSize ?? 22) &&
        (0.5...1.5).contains(stampScale ?? 1) &&
        (-45...45).contains(stampAngle ?? 0) &&
        (0.5...2).contains(waveWeight ?? 1) &&
        (-0.5...0.5).contains(exposure ?? 0) &&
        (0...1).contains(photoOpacity ?? 1) &&
        [gradientA, gradientB, gradientC, waveColor].compactMap { $0 }.allSatisfy { $0.range(of: "^[0-9A-Fa-f]{6}$", options: .regularExpression) != nil } &&
        (gradientAngle.map { $0.isFinite && (-180...180).contains($0) } ?? true) &&
        (photoStyle.map { (0...11).contains($0) } ?? true) &&
        (photoRatio.map { (0...4).contains($0) } ?? true) &&
        (edition == nil || edition == 6) && (-1...1).contains(warmth ?? 0) &&
        version == 2 && (1...2).contains(assetVersion) &&
        (0..<12).contains(paper) && (0..<15).contains(border) &&
        (0..<8).contains(envelope) && (0..<12).contains(postmark) &&
        (0..<60).contains(stampVariant) &&
        tracking.isFinite && (-1...8).contains(tracking) &&
        lineSpacing.isFinite && (0...20).contains(lineSpacing) &&
        grain.isFinite && (0...0.2).contains(grain) &&
        layers.count <= 12 && Set(layers.map(\.id)).count == layers.count &&
        layers.filter { $0.kind == .photo }.count <= 3 &&
        layers.reduce(0, { $0 + ($1.image?.count ?? 0) }) <= 500_000 &&
        layers.allSatisfy(\.isValid)
    }
}

extension EPCardDesign {
    var studioOptions: EPStudioOptions { studio ?? EPStudioOptions() }
}

enum EPStudioPresets {
    static func design(for template: EPTemplate) -> EPCardDesign {
        var value = EPCardDesign()
        var options = EPStudioOptions()
        options.assetVersion = 2
        switch template {
        case .boardingGate: value.palette = .ocean; value.typeface = .technical
            value.stamp = .airplane
            options.wave = .bars
        case .campPatch: value.palette = .forestPost; value.typeface = .modern
            value.stamp = .post21
            options.wave = .mountains
        case .calendarDay: value.palette = .artGallery; value.typeface = .rounded
            value.stamp = .post01
            options.wave = .dots
        case .honeyJar: value.palette = .sand; value.typeface = .humanist
            value.stamp = .post06
            options.wave = .line
        case .tvNight: value.palette = .showa; value.typeface = .typewriter; value.filter = .warm
            value.stamp = .post47
            options.wave = .mirror
        case .libraryLoan: value.palette = .autumn; value.typeface = .classic; options.paper = 1
            value.stamp = .post51
            options.wave = .score
        case .noren: value.palette = .kyoto; value.typeface = .editorial; options.paper = 2
            value.stamp = .post30
            options.wave = .line
        case .snowPost: value.palette = .nightRadio; value.typeface = .airy
            value.stamp = .post03
            options.wave = .mountains
        case .popPrint: value.palette = .risoInk; value.typeface = .poster; options.paper = 8
            value.stamp = .post45
            options.wave = .bars
        case .galleryArch: value.palette = .terracotta; value.typeface = .slanted
            value.stamp = .post42
            options.wave = .line
        case .portPass: value.palette = .seaside; value.typeface = .technical
            value.stamp = .post17
            options.wave = .bars
        case .desertPost: value.palette = .terracotta; value.typeface = .classic
            value.stamp = .post43
            options.wave = .mountains
        case .metroMap: value.palette = .artGallery; value.typeface = .modern
            value.stamp = .post13
            options.wave = .dots
        case .polarDay: value.palette = .iceland; value.typeface = .airy
            value.stamp = .post04
            options.wave = .mirror
        case .botanyLab: value.palette = .forestPost; value.typeface = .editorial
            value.stamp = .post38
            options.wave = .line
        case .marketDay: value.palette = .lemon; value.typeface = .slanted
            value.stamp = .post39
            options.wave = .dots
        case .morningNews: value.palette = .sand; value.typeface = .classic; options.paper = 11
            value.stamp = .post23
            options.wave = .bars
        case .linenBook: value.palette = .autumn; value.typeface = .editorial; options.paper = 6
            value.stamp = .post33
            options.wave = .score
        case .movieStub: value.palette = .cherry; value.typeface = .typewriter
            value.stamp = .post53
            options.wave = .bars
        case .instantDate: value.palette = .showa; value.typeface = .typewriter; value.filter = .warm
            value.stamp = .post19
            options.wave = .dots
        case .blueprint: value.palette = .cobalt; value.typeface = .technical
            value.stamp = .post20
            options.wave = .line
        case .recordSleeve: value.palette = .charcoal; value.typeface = .poster
            value.stamp = .post48
            options.wave = .ring
        case .moonLetter: value.palette = .nightRadio; value.typeface = .airy
            value.stamp = .post41
            options.wave = .mirror
        case .indigoDye: value.palette = .iceland; value.typeface = .classic
            value.stamp = .post09
            options.wave = .line
        case .redSun: value.palette = .kyoto; value.typeface = .editorial
            value.stamp = .post01
            options.wave = .bars
        case .bambooFold: value.palette = .forest; value.typeface = .humanist; options.paper = 2
            value.stamp = .leaf
            options.wave = .line
        case .collageDuo: value.palette = .charcoal; value.typeface = .technical; value.filter = .monochrome
            value.stamp = .post19
            options.wave = .mirror
        case .triptych: value.palette = .artGallery; value.typeface = .airy
            value.stamp = .post22
            options.wave = .bars
        case .memphis: value.palette = .risoInk; value.typeface = .poster
            value.stamp = .post26
            options.wave = .dots
        case .museumTag: value.palette = .artGallery; value.typeface = .modern
            value.stamp = .post11
            options.wave = .score
        case .islandMail: value.palette = .seaside; value.typeface = .typewriter
            value.stamp = .post16
            options.wave = .line
        case .alpinePass: value.palette = .forestPost; value.typeface = .technical
            value.stamp = .post07
            options.wave = .mountains
        case .sunsetBay: value.palette = .sunset; value.typeface = .airy
            value.stamp = .post43
            options.wave = .mirror
        case .filmLab: value.palette = .charcoal; value.typeface = .typewriter
            value.stamp = .post19
            options.wave = .bars
        case .coffeeLetter: value.palette = .autumn; value.typeface = .technical
            value.stamp = .post23
            options.wave = .line
        case .bluePorcelain: value.palette = .iceland; value.typeface = .editorial
            value.stamp = .post06
            options.wave = .mirror
        case .matchaNote: value.palette = .kyoto; value.typeface = .classic
            value.stamp = .leaf
            options.wave = .dots
        case .sakuraWindow: value.palette = .cherry; value.typeface = .slanted
            value.stamp = .post37
            options.wave = .line
        case .cityPress: value.palette = .artGallery; value.typeface = .poster
            value.stamp = .post14
            options.wave = .bars
        case .violetGallery: value.palette = .plum; value.typeface = .editorial
            value.stamp = .post42
            options.wave = .score
        case .london: value.palette = .artGallery; value.typeface = .classic
            value.stamp = .post52
            options.wave = .bars
        case .nightStack: value.palette = .nightRadio; value.typeface = .modern
            value.stamp = .moon
            options.wave = .score
        case .verona: value.palette = .showa; value.typeface = .poster
            value.stamp = .post01
            options.wave = .line
        case .seaCliffs: value.palette = .seaside; value.typeface = .slanted
            value.stamp = .post09
            options.wave = .mirror
        case .oldStreet: value.palette = .autumn; value.typeface = .classic; value.filter = .sepia
            value.stamp = .post15
            options.wave = .line
        case .fourViews: value.palette = .artGallery; value.typeface = .modern
            value.stamp = .post20
            options.wave = .dots
        case .flowerPaper: value.palette = .frenchGarden; options.paper = 2; value.typeface = .slanted
            value.stamp = .post37
            options.wave = .dots
        case .parisLights: value.palette = .nightRadio; value.centered = true
            value.stamp = .post10
            options.wave = .score
        case .tripPrints: value.palette = .kyoto; value.typeface = .typewriter; options.paper = 3
            value.stamp = .post18
            options.wave = .bars
        case .pinkAlbum: value.palette = .rose; value.centered = true
            value.stamp = .heart
            options.wave = .dots
        case .ukiyo: value.palette = .kyoto; options.paper = 2; options.wave = .line
        case .wabi: value.palette = .sand; options.paper = 3; value.showStamp = false
        case .kissaten: value.palette = .showa; value.typeface = .classic; options.paper = 4
        case .seasons: value.palette = .frenchGarden; options.paper = 5
        case .paris: value.palette = .parisBook; value.typeface = .slanted; options.paper = 1
        case .nouveau: value.palette = .forestPost; options.border = 6; options.wave = .line
        case .deco: value.palette = .nightRadio; options.border = 7; value.centered = true
        case .secret: value.palette = .autumn; options.paper = 4; options.postmark = 3
        case .swiss: value.palette = .artGallery; value.typeface = .modern; options.wave = .mirror
        case .bauhaus: value.palette = .risoInk; value.typeface = .poster; options.wave = .dots
        case .editorial: value.palette = .artGallery; value.typeface = .airy; value.showStamp = false
        case .brutalist: value.filter = .monochrome; value.palette = .charcoal; value.typeface = .poster; options.wave = .mountains
        case .scrapbook: value.palette = .autumn; options.paper = 4; options.border = 3
        case .pressed: value.palette = .frenchGarden; options.paper = 3; options.border = 6
        case .riso: value.palette = .risoInk; options.paper = 8; options.grain = 0.06; options.wave = .dots
        case .papercut: value.palette = .terracotta; options.paper = 5; options.wave = .mountains
        case .vinyl: value.palette = .nightRadio; options.wave = .ring; value.showWaveform = false
        case .soundprint: value.palette = .cobalt; options.wave = .orbit; value.showStamp = false; value.showWaveform = false
        case .score: value.palette = .parisBook; options.wave = .score; options.paper = 1
        case .frequency: value.palette = .showa; options.wave = .line; value.typeface = .technical
        case .cinema: value.palette = .charcoal; value.typeface = .modern; options.wave = .line
        case .contact: value.palette = .charcoal; value.typeface = .typewriter; value.showStamp = false
        case .explorer: value.palette = .iceland; options.wave = .mountains; value.typeface = .technical
        case .dream: value.palette = .sunset; options.wave = .orbit; value.filter = .blush
        default: break
        }
        value.studio = options
        return value
    }
}

struct EPSavedDesign: Codable, Identifiable {
    var id = UUID().uuidString
    var name: String
    var template: EPTemplate
    var design: EPCardDesign
}

extension EPCard {
    mutating func applyTemplate(_ template: EPTemplate) {
        let previous = cardDesign
        var next = EPCardDesign.preset(for: template)
        var options = next.studioOptions
        switch template {
        case .soundprint: options.wave = .fingerprint
        case .vinyl: options.wave = .vinyl
        case .midnight: options.wave = .stars
        case .dream: options.wave = .halo
        case .ukiyo: options.wave = .mountains
        case .bauhaus: options.wave = .ring
        case .swiss: options.wave = .bars
        case .paris: options.wave = .score
        case .cinema: options.wave = .mirror
        case .wabi: options.wave = .line
        case .nouveau: options.wave = .orbit
        case .kissaten: options.wave = .dots
        case .riso: options.wave = .mirror
        case .journal: options.wave = .line
        case .deco: options.wave = .halo
        case .gallery: options.wave = .dots
        case .met436535: options.wave = .line
        default: break
        }
        if [.soundprint, .vinyl, .gallery].contains(template) { next.showWaveform = true }
        options.edition = 6
        next.caption = previous.caption
        next.fontName = previous.fontName
        next.photoFrame = previous.photoFrame
        options.layers = previous.studioOptions.layers
        next.studio = options
        EPPhotoCrop(previous).apply(to: &next)
        self.template = template
        design = next
    }
}


import SwiftUI
import CoreText

struct EPInstalledFont: Identifiable {
    let id: String
    let name: String
    let supportsChinese: Bool

    static var favorites: [(String, String)] { [
        ("Iansui-Regular", String(localized: "芫荽手寫體", bundle: EPInterfaceLanguage.bundle)),
        ("Huninn-Regular", String(localized: "粉圓體", bundle: EPInterfaceLanguage.bundle)),
        ("LXGWWenKaiTC-Regular", String(localized: "霞鶩文楷", bundle: EPInterfaceLanguage.bundle)),
        ("NotoSerifTC-Regular", String(localized: "思源宋體", bundle: EPInterfaceLanguage.bundle)),
        ("NotoSansTC-Thin_Regular", String(localized: "思源黑體", bundle: EPInterfaceLanguage.bundle)),
        ("NotoSansTC-Thin_Bold", String(localized: "思源黑體・粗體", bundle: EPInterfaceLanguage.bundle)),
        ("NotoSerifTC-Bold", String(localized: "思源宋體・粗體", bundle: EPInterfaceLanguage.bundle)),
        ("ArialMT", "Arial"),
        ("TimesNewRomanPSMT", "Times New Roman"),
        ("Georgia", "Georgia"),
        ("Verdana", "Verdana"),
        ("Carlito-Regular", "Carlito"),
        ("Caladea-Regular", "Caladea")
    ] }

    static var available: [EPInstalledFont] { available(for: "") }

    static func available(for text: String) -> [EPInstalledFont] {
        let names = CTFontManagerCopyAvailablePostScriptNames() as? [String] ?? []
        let sample = Array("繁體中文".utf16)
        let han = Array(Set(text.utf16.filter { (0x3400...0x9FFF).contains($0) }))
        let favorites = Self.favorites
        let priorities = Dictionary(uniqueKeysWithValues: favorites.enumerated().map { ($1.0, $0) })
        return names.compactMap { id -> EPInstalledFont? in
            let font = CTFontCreateWithName(id as CFString, 16, nil)
            guard CTFontCopyPostScriptName(font) as String == id else { return nil }
            var glyphs = [CGGlyph](repeating: 0, count: sample.count)
            let chinese = CTFontGetGlyphsForCharacters(font, sample, &glyphs, sample.count)
            if !han.isEmpty {
                var actual = [CGGlyph](repeating: 0, count: han.count)
                guard CTFontGetGlyphsForCharacters(font, han, &actual, han.count) else { return nil }
            }
            let display = CTFontCopyDisplayName(font) as String
            let name = display == id ? display : "\(display) · \(id)"
            return EPInstalledFont(id: id, name: priorities[id].map { favorites[$0].1 } ?? name, supportsChinese: chinese)
        }.sorted {
            let first = priorities[$0.id] ?? Int.max
            let second = priorities[$1.id] ?? Int.max
            if first != second { return first < second }
            if $0.supportsChinese != $1.supportsChinese { return $0.supportsChinese }
            return $0.name.localizedStandardCompare($1.name) == .orderedAscending
        }
    }
}

@MainActor
enum EPFontFiles {
    private static let directory = URL.applicationSupportDirectory.appending(path: "EchoPost/Fonts", directoryHint: .isDirectory)

    static func registerSavedFonts() {
        for face in ["Iansui", "Huninn", "LXGWWenKaiTC", "NotoSansTC", "NotoSerifTC", "Carlito", "Caladea"] {
            if let url = Bundle.main.url(forResource: face, withExtension: "ttf") {
                CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
            }
        }
        let files = try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
        for url in files ?? [] {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }

    static func add(_ source: URL) throws {
        let scoped = source.startAccessingSecurityScopedResource()
        defer { if scoped { source.stopAccessingSecurityScopedResource() } }
        let manager = FileManager.default
        try manager.createDirectory(at: directory, withIntermediateDirectories: true)
        let target = directory.appending(path: UUID().uuidString).appendingPathExtension(source.pathExtension)
        guard try source.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true else {
            throw EPFailure.message(String(localized: "請選擇字型檔。", bundle: EPInterfaceLanguage.bundle))
        }
        try manager.copyItem(at: source, to: target)
        guard CTFontManagerRegisterFontsForURL(target as CFURL, .process, nil) else {
            try? manager.removeItem(at: target)
            throw EPFailure.message(String(localized: "字型已存在或檔案無法使用。", bundle: EPInterfaceLanguage.bundle))
        }
    }
}

extension EPCardDesign {
    func headingFont(compact: Bool) -> Font {
        if let size = studioOptions.headingSize {
            let points = compact ? size * 0.77 : size
            if let fontName { return .custom(fontName, size: points) }
            return .system(size: points, weight: .semibold, design: typeface.fontDesign)
        }
        guard let fontName else { return typeface.heading(compact: compact) }
        return .custom(fontName, size: compact ? 17 : 22, relativeTo: compact ? .headline : .title2)
    }

    func writingFont(_ style: Font.TextStyle) -> Font {
        guard let fontName else { return typeface.textFont(style) }
        return .custom(fontName, size: style == .caption ? 12 : 17, relativeTo: style)
    }
}

extension EPCardTypeface {
    func textFont(_ style: Font.TextStyle) -> Font {
        let base = Font.system(style, design: fontDesign)
        switch self {
        case .classic: return base.italic()
        case .slanted: return base.weight(.medium).italic()
        case .poster: return base.weight(.black)
        case .technical, .modern: return base.bold()
        case .airy: return base.weight(.light)
        case .rounded: return base.weight(.medium)
        default: return base
        }
    }

    func heading(compact: Bool) -> Font {
        let style: Font.TextStyle = compact ? .headline : .title2
        switch self {
        case .poster: return .system(compact ? .title3 : .largeTitle, design: .default, weight: .black)
        case .classic: return .system(style, design: .serif, weight: .regular).italic()
        case .slanted: return .system(style, design: .serif, weight: .medium).italic()
        case .airy: return .system(style, design: .serif, weight: .light)
        case .technical: return .system(style, design: .monospaced, weight: .bold)
        case .humanist: return .system(style, design: .rounded, weight: .regular)
        case .modern: return .system(style, design: .default, weight: .bold)
        default: return .system(style, design: fontDesign, weight: .semibold)
        }
    }
}

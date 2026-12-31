import Foundation

nonisolated func epText(_ chinese: String, _ english: String) -> String {
    (UserDefaults.standard.string(forKey: EPInterfaceLanguage.key) ?? EPInterfaceLanguage.defaultCode) == "en" ? english : chinese
}

nonisolated enum EPInterfaceLanguage {
    static let key = "EchoPost.interfaceLanguage"
    static let defaultCode = Locale.preferredLanguages.first?.hasPrefix("en") == true ? "en" : "zh-Hant"
    private static let english = localizedBundle("en")
    private static let chinese = localizedBundle("zh-Hant")

    private static func localizedBundle(_ code: String) -> Bundle {
        guard let url = Bundle.main.url(forResource: code, withExtension: "lproj"),
              let bundle = Bundle(url: url) else { return .main }
        return bundle
    }

    static func postcardCount(_ count: Int) -> String {
        epText("\(count) 件作品", count == 1 ? "1 postcard" : "\(count) postcards")
    }

    static var bundle: Bundle {
        (UserDefaults.standard.string(forKey: key) ?? defaultCode) == "en" ? english : chinese
    }
}


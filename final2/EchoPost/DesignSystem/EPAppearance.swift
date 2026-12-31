import SwiftUI

enum EPAppearance: String, CaseIterable, Identifiable {
    case system, daylight, midnight
    var id: String { rawValue }
    var title: String {
        switch self { case .system: String(localized: "跟隨系統", bundle: EPInterfaceLanguage.bundle); case .daylight: String(localized: "日光", bundle: EPInterfaceLanguage.bundle); case .midnight: String(localized: "午夜", bundle: EPInterfaceLanguage.bundle) }
    }
    var scheme: ColorScheme? {
        switch self { case .system: nil; case .daylight: .light; case .midnight: .dark }
    }
}

struct EPAppearancePicker: View {
    @AppStorage("EchoPost.appearance") private var appearance = EPAppearance.system.rawValue
    var body: some View {
        Picker(String(localized: "外觀", bundle: EPInterfaceLanguage.bundle), selection: $appearance) {
            ForEach(EPAppearance.allCases) { value in Text(value.title).tag(value.rawValue) }
        }
        NavigationLink(String(localized: "App 字體", bundle: EPInterfaceLanguage.bundle)) { EPAppFontPicker() }
    }
}

private struct EPAppFontPicker: View {
    @AppStorage("EchoPost.interfaceFont") private var selected = ""
    @State private var fonts: [EPInstalledFont] = []
    @State private var query = ""

    var body: some View {
        List {
            Section {
                choice("", String(localized: "系統預設", bundle: EPInterfaceLanguage.bundle))
            } footer: {
                Text(String(localized: "只變更 App 介面，明信片使用自己的字體設定。", bundle: EPInterfaceLanguage.bundle))
            }
            Section(String(localized: "支援繁體中文", bundle: EPInterfaceLanguage.bundle)) {
                ForEach(fonts.filter { $0.name.localizedStandardContains(query) || query.isEmpty }) { font in
                    choice(font.id, font.name)
                }
            }
        }
        .navigationTitle(String(localized: "App 字體", bundle: EPInterfaceLanguage.bundle))
        .searchable(text: $query, prompt: String(localized: "搜尋字體", bundle: EPInterfaceLanguage.bundle))
        .task {
            fonts = EPInstalledFont.available.filter(\.supportsChinese)
        }
    }

    private func choice(_ id: String, _ name: String) -> some View {
        Button {
            selected = id
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 5) {
                    Text(name).font(.caption).foregroundStyle(.secondary)
                    Text(String(localized: "寫一封信給未來的自己", bundle: EPInterfaceLanguage.bundle))
                        .font(id.isEmpty ? .body : .custom(id, size: 17, relativeTo: .body))
                }
                Spacer()
                if selected == id { Image(systemName: "checkmark").accessibilityHidden(true) }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected == id ? .isSelected : [])
    }
}

private struct EPInterfaceFont: ViewModifier {
    @AppStorage("EchoPost.interfaceFont") private var selected = ""
    let original: Font?
    let size: CGFloat
    let style: Font.TextStyle

    func body(content: Content) -> some View {
        content.font(selected.isEmpty ? original : .custom(selected, size: size, relativeTo: style))
    }
}

extension View {
    func epInterfaceFont(_ original: Font? = nil, size: CGFloat = 17, style: Font.TextStyle = .body) -> some View {
        modifier(EPInterfaceFont(original: original, size: size, style: style))
    }
}

struct EPInterfaceLanguagePicker: View {
    @AppStorage(EPInterfaceLanguage.key) private var language = EPInterfaceLanguage.defaultCode

    var body: some View {
        Picker(selection: $language) {
            Text(verbatim: "繁體中文").tag("zh-Hant")
            Text(verbatim: "English").tag("en")
        } label: {
            Label {
                Text(verbatim: language == "en" ? "Language" : "語言")
            } icon: {
                Image(systemName: "globe")
            }
        }
        .pickerStyle(.menu)
    }
}

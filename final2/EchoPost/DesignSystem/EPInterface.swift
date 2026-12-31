import SwiftUI

enum EPInterface {
    static let pageInset: CGFloat = 24
    static let sectionGap: CGFloat = 24
    static let itemGap: CGFloat = 12
    static let corner: CGFloat = 12
    enum Space {
        static let micro: CGFloat = 4, small: CGFloat = 8, item: CGFloat = 12
        static let row: CGFloat = 16, page: CGFloat = 24, section: CGFloat = 32, hero: CGFloat = 48
    }
    enum Radius {
        static let field: CGFloat = 8, panel: CGFloat = 12, hero: CGFloat = 20
    }
    static let title = Font.custom("HelveticaNeue-Medium", size: 32, relativeTo: .largeTitle)
    static let pageTitle = Font.custom("HelveticaNeue-Medium", size: 24, relativeTo: .title2)
    static let sectionTitle = Font.system(.title3, weight: .semibold)
    static let body = Font.custom("HelveticaNeue", size: 16, relativeTo: .body)
    static let caption = Font.system(.footnote)
    static func motion(reduce: Bool) -> Animation? { reduce ? nil : .easeInOut(duration: 0.22) }
}

struct EPPageHeading: View {
    let title: String
    let subtitle: String
    var body: some View {
        VStack(alignment:.leading,spacing:8) {
            Text(subtitle.uppercased()).font(.caption.monospaced()).tracking(2).foregroundStyle(EPStyle.muted)
            Text(title).accessibilityAddTraits(.isHeader).epInterfaceFont(EPInterface.title, size: 32, style: .largeTitle).foregroundStyle(EPStyle.ink)
        }.frame(maxWidth:.infinity,alignment:.leading)
    }
}
struct EPFeatureEmptyState: View {
    let symbol: String
    let title: String
    let message: String
    var body: some View {
        VStack(alignment:.leading,spacing:14) {
            Image(systemName:symbol).font(.title).foregroundStyle(EPStyle.green)
            Text(title).font(.title3.weight(.semibold))
            Text(message).font(.body).foregroundStyle(EPStyle.muted).fixedSize(horizontal:false,vertical:true)
        }.frame(maxWidth:.infinity,alignment:.leading).padding(.vertical,28)
    }
}

// Keep stored categories and filter identifiers independent of the display language.
enum EPInterfaceLabel {
    static func title(_ key: String) -> String {
        switch key {
        case "全部": String(localized: "全部", bundle: EPInterfaceLanguage.bundle)
        case "旅行": String(localized: "旅行", bundle: EPInterfaceLanguage.bundle)
        case "生活": String(localized: "生活", bundle: EPInterfaceLanguage.bundle)
        case "復古": String(localized: "復古", bundle: EPInterfaceLanguage.bundle)
        case "日系": String(localized: "日系", bundle: EPInterfaceLanguage.bundle)
        case "藝術": String(localized: "藝術", bundle: EPInterfaceLanguage.bundle)
        case "聲音": String(localized: "聲音", bundle: EPInterfaceLanguage.bundle)
        case "膠囊": String(localized: "膠囊", bundle: EPInterfaceLanguage.bundle)
        case "日常": String(localized: "日常", bundle: EPInterfaceLanguage.bundle)
        case "家鄉": String(localized: "家鄉", bundle: EPInterfaceLanguage.bundle)
        case "青春": String(localized: "青春", bundle: EPInterfaceLanguage.bundle)
        case "陪伴": String(localized: "陪伴", bundle: EPInterfaceLanguage.bundle)
        case "想念": String(localized: "想念", bundle: EPInterfaceLanguage.bundle)
        case "藝廊": String(localized: "藝廊", bundle: EPInterfaceLanguage.bundle)
        case "手帳": String(localized: "手帳", bundle: EPInterfaceLanguage.bundle)
        case "收藏桌": String(localized: "收藏桌", bundle: EPInterfaceLanguage.bundle)
        case "檔案館": String(localized: "檔案館", bundle: EPInterfaceLanguage.bundle)
        case "全部作品": String(localized: "全部作品", bundle: EPInterfaceLanguage.bundle)
        case "時光膠囊": String(localized: "時光膠囊", bundle: EPInterfaceLanguage.bundle)
        case "草稿": String(localized: "草稿", bundle: EPInterfaceLanguage.bundle)
        case "文字": String(localized: "文字", bundle: EPInterfaceLanguage.bundle)
        case "色彩": String(localized: "色彩", bundle: EPInterfaceLanguage.bundle)
        case "調整": String(localized: "調整", bundle: EPInterfaceLanguage.bundle)
        case "照片": String(localized: "照片", bundle: EPInterfaceLanguage.bundle)
        case "排版": String(localized: "排版", bundle: EPInterfaceLanguage.bundle)
        case "音波": String(localized: "音波", bundle: EPInterfaceLanguage.bundle)
        case "材質": String(localized: "材質", bundle: EPInterfaceLanguage.bundle)
        case "設計": String(localized: "設計", bundle: EPInterfaceLanguage.bundle)
        case "經典": String(localized: "經典", bundle: EPInterfaceLanguage.bundle)
        case "館藏": String(localized: "館藏", bundle: EPInterfaceLanguage.bundle)
        case "相框": String(localized: "相框", bundle: EPInterfaceLanguage.bundle)
        case "極簡": String(localized: "極簡", bundle: EPInterfaceLanguage.bundle)
        case "花園": String(localized: "花園", bundle: EPInterfaceLanguage.bundle)
        case "電影": String(localized: "電影", bundle: EPInterfaceLanguage.bundle)
        case "拼貼": String(localized: "拼貼", bundle: EPInterfaceLanguage.bundle)
        case "幾何": String(localized: "幾何", bundle: EPInterfaceLanguage.bundle)
        case "自然": String(localized: "自然", bundle: EPInterfaceLanguage.bundle)
        case "油畫": String(localized: "油畫", bundle: EPInterfaceLanguage.bundle)
        case "花草": String(localized: "花草", bundle: EPInterfaceLanguage.bundle)
        case "古典": String(localized: "古典", bundle: EPInterfaceLanguage.bundle)
        case "插畫": String(localized: "插畫", bundle: EPInterfaceLanguage.bundle)
        case "底片": String(localized: "底片", bundle: EPInterfaceLanguage.bundle)
        case "動物": String(localized: "動物", bundle: EPInterfaceLanguage.bundle)
        case "心意": String(localized: "心意", bundle: EPInterfaceLanguage.bundle)
        default: key
        }
    }
}

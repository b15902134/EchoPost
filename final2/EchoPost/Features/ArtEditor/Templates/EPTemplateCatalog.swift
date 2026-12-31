import SwiftUI
import PhotosUI

extension EPTemplate {
    var family: String {
        switch self {
        case .boardingGate, .campPatch: "旅行"
        case .calendarDay, .honeyJar: "生活"
        case .tvNight, .libraryLoan: "復古"
        case .noren, .snowPost: "日系"
        case .popPrint, .galleryArch: "藝術"
        case .portPass, .desertPost, .metroMap, .polarDay: "旅行"
        case .botanyLab, .marketDay, .morningNews, .linenBook: "生活"
        case .movieStub, .instantDate, .blueprint, .recordSleeve: "復古"
        case .moonLetter, .indigoDye, .redSun, .bambooFold: "日系"
        case .collageDuo, .triptych, .memphis, .museumTag: "藝術"
        case .islandMail, .alpinePass, .sunsetBay: "旅行"
        case .filmLab, .coffeeLetter: "復古"
        case .bluePorcelain: "生活"
        case .matchaNote, .sakuraWindow: "日系"
        case .cityPress, .violetGallery: "藝術"
        case .london, .verona, .seaCliffs, .parisLights: "旅行"
        case .oldStreet, .nightStack, .tripPrints: "復古"
        case .flowerPaper, .pinkAlbum, .fourViews: "生活"
        case .voyage, .journal, .ticket, .airmail: "旅行"
        case .film, .polaroid, .cassette, .midnight: "復古"
        case .everyday, .nature, .botanical, .gallery: "生活"
        case .vinyl, .soundprint, .score, .frequency: "聲音"
        case .ukiyo, .wabi, .kissaten, .seasons: "日系"
        case .paris, .nouveau, .deco, .secret: "古典"
        default: museumCover?.layout.rawValue ?? webArtwork?.family ?? "藝術"
        }
    }
    var subtitle: String {
        switch self {
        case .boardingGate: String(localized: "航線與登機門票根", bundle: EPInterfaceLanguage.bundle)
        case .campPatch: String(localized: "山稜剪影與松綠營牌", bundle: EPInterfaceLanguage.bundle)
        case .calendarDay: String(localized: "撕頁月曆與紅色日期", bundle: EPInterfaceLanguage.bundle)
        case .honeyJar: String(localized: "琥珀蜂巢與奶油標籤", bundle: EPInterfaceLanguage.bundle)
        case .tvNight: String(localized: "老電視螢幕與調頻旋鈕", bundle: EPInterfaceLanguage.bundle)
        case .libraryLoan: String(localized: "紅色館章與借閱格線", bundle: EPInterfaceLanguage.bundle)
        case .noren: String(localized: "分片暖簾與靛色店招", bundle: EPInterfaceLanguage.bundle)
        case .snowPost: String(localized: "細雪夜空與銀白雪脊", bundle: EPInterfaceLanguage.bundle)
        case .popPrint: String(localized: "桃紅與鈷藍錯版紙邊", bundle: EPInterfaceLanguage.bundle)
        case .galleryArch: String(localized: "赭石拱廊與階梯色帶", bundle: EPInterfaceLanguage.bundle)
        case .portPass: String(localized: "孔線票根與登船編號", bundle: EPInterfaceLanguage.bundle)
        case .desertPost: String(localized: "陶土色階與沙漠日輪", bundle: EPInterfaceLanguage.bundle)
        case .metroMap: String(localized: "彩色路線與站名標籤", bundle: EPInterfaceLanguage.bundle)
        case .polarDay: String(localized: "冰藍邊欄與經緯格線", bundle: EPInterfaceLanguage.bundle)
        case .botanyLab: String(localized: "標本編號與森綠細框", bundle: EPInterfaceLanguage.bundle)
        case .marketDay: String(localized: "檸檬黃棋盤格與手寫題名", bundle: EPInterfaceLanguage.bundle)
        case .morningNews: String(localized: "雙線報頭與新聞紙紋", bundle: EPInterfaceLanguage.bundle)
        case .linenBook: String(localized: "布紋書脊與燙金書籤", bundle: EPInterfaceLanguage.bundle)
        case .movieStub: String(localized: "酒紅底紙與放映場次", bundle: EPInterfaceLanguage.bundle)
        case .instantDate: String(localized: "寬邊相紙與橙色日期", bundle: EPInterfaceLanguage.bundle)
        case .blueprint: String(localized: "靛藍方格與沖印刻度", bundle: EPInterfaceLanguage.bundle)
        case .recordSleeve: String(localized: "黑膠唱片與雙色側標", bundle: EPInterfaceLanguage.bundle)
        case .moonLetter: String(localized: "金色月相與深藍夜紙", bundle: EPInterfaceLanguage.bundle)
        case .indigoDye: String(localized: "靛青波紋與白色題簽", bundle: EPInterfaceLanguage.bundle)
        case .redSun: String(localized: "朱紅日輪與直排刊頭", bundle: EPInterfaceLanguage.bundle)
        case .bambooFold: String(localized: "淡綠折紙與竹節細線", bundle: EPInterfaceLanguage.bundle)
        case .collageDuo: String(localized: "黑白影像與底片序號", bundle: EPInterfaceLanguage.bundle)
        case .triptych: String(localized: "單幅照片與藝廊細線", bundle: EPInterfaceLanguage.bundle)
        case .memphis: String(localized: "幾何色塊與錯位排版", bundle: EPInterfaceLanguage.bundle)
        case .museumTag: String(localized: "留白展牆與編目標籤", bundle: EPInterfaceLanguage.bundle)
        case .islandMail: String(localized: "珊瑚紅與海藍航空信邊", bundle: EPInterfaceLanguage.bundle)
        case .alpinePass: String(localized: "山綠票根與虛線撕口", bundle: EPInterfaceLanguage.bundle)
        case .sunsetBay: String(localized: "夕陽漸層與暖橘色帶", bundle: EPInterfaceLanguage.bundle)
        case .filmLab: String(localized: "黑色底片與兩側齒孔", bundle: EPInterfaceLanguage.bundle)
        case .coffeeLetter: String(localized: "奶油紙張與咖啡色收據", bundle: EPInterfaceLanguage.bundle)
        case .bluePorcelain: String(localized: "青花藍與雙層細瓷邊", bundle: EPInterfaceLanguage.bundle)
        case .matchaNote: String(localized: "抹茶色直排邊欄與朱印", bundle: EPInterfaceLanguage.bundle)
        case .sakuraWindow: String(localized: "櫻粉窗框與春日題箋", bundle: EPInterfaceLanguage.bundle)
        case .cityPress: String(localized: "黑紅刊頭與雜誌編號", bundle: EPInterfaceLanguage.bundle)
        case .violetGallery: String(localized: "暮紫展牆與金色展籤", bundle: EPInterfaceLanguage.bundle)
        case .london: String(localized: "細線刊頭與城市全景", bundle: EPInterfaceLanguage.bundle)
        case .nightStack: String(localized: "夜色底紙與雙層白框", bundle: EPInterfaceLanguage.bundle)
        case .verona: String(localized: "暖黃紙色與海藍印記", bundle: EPInterfaceLanguage.bundle)
        case .seaCliffs: String(localized: "海岸全景與斜體題字", bundle: EPInterfaceLanguage.bundle)
        case .oldStreet: String(localized: "懷舊色調與手工紙邊", bundle: EPInterfaceLanguage.bundle)
        case .fourViews: String(localized: "單幅風景與磚紅色標籤", bundle: EPInterfaceLanguage.bundle)
        case .flowerPaper: String(localized: "花紙紋理與象牙白題簽", bundle: EPInterfaceLanguage.bundle)
        case .parisLights: String(localized: "深藍夜幕與金色星光", bundle: EPInterfaceLanguage.bundle)
        case .tripPrints: String(localized: "旅行相紙與錯落留白", bundle: EPInterfaceLanguage.bundle)
        case .pinkAlbum: String(localized: "柔粉紙張與拱門相框", bundle: EPInterfaceLanguage.bundle)
        case .voyage: String(localized: "經典白框，收藏沿途風景", bundle: EPInterfaceLanguage.bundle)
        case .film: String(localized: "黑白底片與電影齒孔", bundle: EPInterfaceLanguage.bundle)
        case .everyday: String(localized: "柔和圓角，留住生活片刻", bundle: EPInterfaceLanguage.bundle)
        case .nature: String(localized: "清新色調與自然細節", bundle: EPInterfaceLanguage.bundle)
        case .polaroid: String(localized: "寬白框與置中的時光標籤", bundle: EPInterfaceLanguage.bundle)
        case .journal: String(localized: "圖文並排的旅行筆記", bundle: EPInterfaceLanguage.bundle)
        case .midnight: String(localized: "全幅影像與夜色字句", bundle: EPInterfaceLanguage.bundle)
        case .botanical: String(localized: "拱形畫框與植物印記", bundle: EPInterfaceLanguage.bundle)
        case .ticket: String(localized: "把回憶印成一張單程票", bundle: EPInterfaceLanguage.bundle)
        case .airmail: String(localized: "航空信條紋與郵政標記", bundle: EPInterfaceLanguage.bundle)
        case .gallery: String(localized: "留白、極簡與作品感", bundle: EPInterfaceLanguage.bundle)
        case .cassette: String(localized: "為今天錄一卷混音帶", bundle: EPInterfaceLanguage.bundle)
        default: museumCover == nil ? String(localized: "獨立構圖 · ", bundle: EPInterfaceLanguage.bundle) + EPInterfaceLabel.title(family) + String(localized: "藝術系列", bundle: EPInterfaceLanguage.bundle) : "The Met · " + EPInterfaceLabel.title(family)
        }
    }
}

struct EPTemplateCatalog: View {
    var onSelect: (() -> Void)? = nil
    @State private var collection = "設計"
    @State private var styleIndex = 0
    private var styleNames: [String] {
        [epText("全系列", "All styles"), epText("日系", "Japanese"), epText("復古", "Vintage"),
         epText("底片", "Film"), epText("極簡", "Minimal"), epText("手寫", "Journal"), epText("聲音藝術", "Sound art"), epText("藝術選輯", "Art highlights")]
    }
    private var curated: [[EPTemplate]] {
        [[], [.matchaNote, .noren, .sakuraWindow, .bambooFold, .redSun],
         [.oldStreet, .tvNight, .libraryLoan, .movieStub, .morningNews],
         [.filmLab, .tripPrints, .instantDate, .collageDuo, .triptych],
         [.museumTag, .galleryArch, .polarDay, .blueprint, .linenBook],
         [.moonLetter, .coffeeLetter, .flowerPaper, .pinkAlbum, .calendarDay],
         [.soundprint, .vinyl, .midnight, .dream, .ukiyo, .bauhaus, .swiss],
         [.ukiyo, .met436535, .swiss, .bauhaus, .nouveau, .deco, .wabi, .kissaten, .riso, .journal, .cinema, .soundprint, .vinyl, .paris, .gallery]]
    }
    private let collections = ["設計", "經典", "館藏", "相框"]
    private var catalogue: [EPTemplate] {
        if styleIndex != 0 { return curated[styleIndex] }
        if scope != "全部" || !query.isEmpty { return EPTemplate.allCases }
        switch collection {
        case "經典": return EPTemplate.classics
        case "設計": return EPTemplate.legacyCovers
        case "相框": return EPTemplate.allCases.filter { $0.webArtwork != nil }
        default: return EPTemplate.covers
        }
    }
    private var categories: [String] {
        ["全部"] + Set(catalogue.map(\.family)).sorted()
    }
    @Environment(\.dynamicTypeSize) private var typeSize
    @Binding var card: EPCard
    let imageURL: URL?
    @Binding var family: String
    @State private var query = ""
    @State private var scope = "全部"
    @AppStorage("EPFavoriteTemplates5") private var favoriteIDs = ""
    @AppStorage("EPRecentTemplates5") private var recentIDs = ""
    private var favorites: [String] { favoriteIDs.split(separator: ",").map(String.init) }
    private var recent: [String] { recentIDs.split(separator: ",").map(String.init) }
    private var templates: [EPTemplate] {
        let items = catalogue.filter {
            (family == "全部" || $0.family == family) &&
            (query.isEmpty || ($0.title + $0.subtitle).localizedCaseInsensitiveContains(query)) &&
            (scope != "最愛" || favorites.contains($0.rawValue)) &&
            (scope != "最近" || recent.contains($0.rawValue))
        }
        return scope == "最近" ? items.sorted { (recent.firstIndex(of:$0.rawValue) ?? 99) < (recent.firstIndex(of:$1.rawValue) ?? 99) } : items
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            TextField(epText("搜尋模板", "Search templates"), text: $query, prompt: Text(epText("搜尋模板或風格", "Search templates or styles")).foregroundColor(EPStyle.muted))
                .textFieldStyle(.plain).padding(.horizontal, 12).frame(minHeight: 44)
                .background(EPStyle.card, in: RoundedRectangle(cornerRadius: EPInterface.Radius.field))
            Picker(String(localized: "模板清單", bundle: EPInterfaceLanguage.bundle),selection:$scope) {
                Text(String(localized: "全部", bundle: EPInterfaceLanguage.bundle)).tag("全部"); Text(String(localized: "最愛", bundle: EPInterfaceLanguage.bundle)).tag("最愛"); Text(String(localized: "最近", bundle: EPInterfaceLanguage.bundle)).tag("最近")
            }.pickerStyle(.segmented)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack {
                    ForEach(styleNames.indices, id: \.self) { index in
                        Button(styleNames[index]) { styleIndex = index; family = "全部" }
                            .buttonStyle(.bordered)
                            .tint(styleIndex == index ? EPStyle.green : EPStyle.muted)
                            .accessibilityAddTraits(styleIndex == index ? .isSelected : [])
                    }
                }
            }
            if styleIndex == 0 && scope == "全部" && query.isEmpty {
                Picker(String(localized: "系列", bundle: EPInterfaceLanguage.bundle), selection: $collection) {
                    ForEach(collections, id: \.self) { Text(EPInterfaceLabel.title($0)).tag($0) }
                }.pickerStyle(.menu)
            }
            HStack {
                Text(String(localized: "\(templates.count) 款", bundle: EPInterfaceLanguage.bundle)).font(.caption).foregroundStyle(EPStyle.muted)
                Spacer()
                Picker(String(localized: "模板分類", bundle: EPInterfaceLanguage.bundle), selection: $family) {
                ForEach(categories, id: \.self) { Text(EPInterfaceLabel.title($0)).tag($0) }
            }.pickerStyle(.menu)
            }
            .onChange(of: collection) { _, _ in family = "全部" }
            .onChange(of: scope) { _, _ in family = "全部" }
            .onChange(of: query.isEmpty) { _, _ in family = "全部" }
            if templates.isEmpty {
                EPFeatureEmptyState(symbol: "square.grid.2x2", title: String(localized: "沒有符合的模板", bundle: EPInterfaceLanguage.bundle), message: String(localized: "試試其他分類，或從全部模板加入最愛。", bundle: EPInterfaceLanguage.bundle))
            }
            Text(String(localized: "換款會保留照片、文字和自訂圖層。", bundle: EPInterfaceLanguage.bundle))
                .font(.caption).foregroundStyle(EPStyle.muted)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: typeSize.isAccessibilitySize ? 260 : 145), spacing: 14)], alignment: .leading, spacing: 18) {
                ForEach(templates) { template in
                    VStack(alignment:.leading,spacing:4) {
                    EPTemplateChoice(card: card, template: template, imageURL: imageURL) {
                        recentIDs = ([template.rawValue] + recent.filter { $0 != template.rawValue }).prefix(12).joined(separator:",")
                        if card.design == nil || card.template != template || card.cardDesign.studioOptions.photoStyle != nil { card.applyTemplate(template) }
                        onSelect?()
                    }
                    if let art = template.museumCover, let url = URL(string: "https://www.metmuseum.org/art/collection/search/\(art.id)") { Link(String(localized: "館藏原作 ↗", bundle: EPInterfaceLanguage.bundle), destination: url).font(.caption) }
                    if let art = template.webArtwork, let url = URL(string: "https://openclipart.org/detail/\(art.id)") { Link(String(localized: "相框原作 ↗", bundle: EPInterfaceLanguage.bundle), destination: url).font(.caption) }
                    Button {
                        var values = favorites
                        if values.contains(template.rawValue) { values.removeAll { $0 == template.rawValue } }
                        else { values.append(template.rawValue) }
                        favoriteIDs = values.joined(separator:",")
                    } label: {
                        Label(favorites.contains(template.rawValue) ? String(localized: "已加入最愛", bundle: EPInterfaceLanguage.bundle) : String(localized: "加入最愛", bundle: EPInterfaceLanguage.bundle),systemImage:favorites.contains(template.rawValue) ? "heart.fill" : "heart")
                            .font(.caption).frame(minHeight:44)
                    }.buttonStyle(.plain).accessibilityLabel(template.title + String(localized: "，切換最愛", bundle: EPInterfaceLanguage.bundle))
                    }
                }
            }
        }
    }
}

struct EPTemplateChoice: View {
    let card: EPCard
    let template: EPTemplate
    let imageURL: URL?
    let action: () -> Void
    private var selected: Bool { card.design != nil && card.template == template && card.cardDesign.studioOptions.photoStyle == nil }
    private var sample: EPCard {
        var value = card
        value.applyTemplate(template)
        if imageURL == nil { value.isDemo = true }
        if value.title.isEmpty { value.title = template.title }
        return value
    }
    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 10) {
                EPTemplateThumbnail(card: sample, imageURL: imageURL)
                    .padding(.horizontal, 8)
                    .background(sample.cardDesign.palette.accent.opacity(0.09), in: RoundedRectangle(cornerRadius: 12))
                HStack(spacing: 4) {
                    ForEach(sample.cardDesign.palette.swatches, id: \.self) { hex in
                        Circle().fill(Color(epHex: hex)).frame(width: 11, height: 11)
                    }
                    Spacer()
                    Text(EPInterfaceLabel.title(template.family)).font(.caption2).foregroundStyle(EPStyle.muted)
                }
                HStack(spacing: 5) {
                    Text(template.title).font(.subheadline.weight(.semibold))
                    Spacer(minLength: 0)
                    if selected { Image(systemName: "checkmark.circle.fill") }
                }
                Text(template.subtitle).font(.caption2).foregroundStyle(EPStyle.muted)
                    .fixedSize(horizontal: false, vertical: true).frame(minHeight: 30, alignment: .topLeading)
            }
            .padding(10).foregroundStyle(EPStyle.green)
            .background(EPStyle.card, in: RoundedRectangle(cornerRadius: 16))
            .shadow(color: EPStyle.ink.opacity(0.06), radius: 6, y: 3)
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(selected ? EPStyle.green : EPStyle.line, lineWidth: selected ? 2 : 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(template.title + "，" + template.subtitle)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

#Preview("選擇模板") {
    ScrollView {
        EPTemplateCatalog(card: .constant(EPCard(sender: "小安", recipient: "阿晴", place: "七星潭", category: "旅行", soundDescription: "海浪拍打石灘的聲音")), imageURL: nil, family: .constant("全部"))
            .padding(20)
    }.frame(width: 390, height: 800).background(EPStyle.paper)
}

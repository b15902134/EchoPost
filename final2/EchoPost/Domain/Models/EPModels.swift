import CoreGraphics
import Foundation

enum EPKind: String, Codable, CaseIterable {
    case draft, memory, sent, received, capsule
}

enum EPTemplate: String, Codable, CaseIterable, Identifiable {
    case london, nightStack, verona, seaCliffs, oldStreet, fourViews, flowerPaper, parisLights, tripPrints, pinkAlbum
    case islandMail, alpinePass, sunsetBay, filmLab, coffeeLetter, bluePorcelain, matchaNote, sakuraWindow, cityPress, violetGallery
    case portPass, desertPost, metroMap, polarDay, botanyLab, marketDay, morningNews, linenBook, movieStub, instantDate
    case blueprint, recordSleeve, moonLetter, indigoDye, redSun, bambooFold, collageDuo, triptych, memphis, museumTag
    case boardingGate, campPatch, calendarDay, honeyJar, tvNight, libraryLoan, noren, snowPost, popPrint, galleryArch
    case web226924
    case web310861
    case web168919
    case web193036
    case web280234
    case web308723
    case web325241
    case web307668
    case web314946
    case web123025
    case web205823
    case web254289
    case web183144
    case web269920
    case web275089
    case web267431
    case web310749
    case web224557
    case web289222
    case web161875
    case web310859
    case web183554
    case web191189
    case web175704
    case web321320
    case web282878
    case web347972
    case web226917
    case web276936
    case web194343
    case web291004
    case web338418
    case web308721
    case web296293
    case web188800
    case web297200
    case web320448
    case web227730
    case web290851
    case web140395
    case web169110
    case web338589
    case web304389
    case web270309
    case web232029
    case web49345
    case web310487
    case web332593
    case web268327
    case web64213
    case met45434
    case met918311
    case met375808
    case met339760
    case met655951
    case met333990
    case met55285
    case met918306
    case met436535
    case met11145
    case met53192
    case met459241
    case met384022
    case met437654
    case met334125
    case met336327
    case met37053
    case met918293
    case met436528
    case met459193
    case met55609
    case met36722
    case met383485
    case met11122
    case met715672
    case met459123
    case met45283
    case met918304
    case met437998
    case met438015
    case met37196
    case met918307
    case met365338
    case met11125
    case met715686
    case met436532
    case met49931
    case met461548
    case met436819
    case met437657
    case met55281
    case met55587
    case met337071
    case met333817
    case met366085
    case met437835
    case met53659
    case met461566
    case met437658
    case met12116

    static let covers: [Self] = [
        .met45434,
        .met918311,
        .met375808,
        .met339760,
        .met655951,
        .met333990,
        .met55285,
        .met918306,
        .met436535,
        .met11145,
        .met53192,
        .met459241,
        .met384022,
        .met437654,
        .met334125,
        .met336327,
        .met37053,
        .met918293,
        .met436528,
        .met459193,
        .met55609,
        .met36722,
        .met383485,
        .met11122,
        .met715672,
        .met459123,
        .met45283,
        .met918304,
        .met437998,
        .met438015,
        .met37196,
        .met918307,
        .met365338,
        .met11125,
        .met715686,
        .met436532,
        .met49931,
        .met461548,
        .met436819,
        .met437657,
        .met55281,
        .met55587,
        .met337071,
        .met333817,
        .met366085,
        .met437835,
        .met53659,
        .met461566,
        .met437658,
        .met12116,
    ]
    static let classics: [Self] = [
        .voyage, .film, .everyday, .nature, .polaroid, .journal, .midnight, .botanical, .ticket, .airmail, .gallery, .cassette,
        .ukiyo, .wabi, .kissaten, .seasons, .paris, .nouveau, .deco, .secret, .swiss, .bauhaus, .editorial, .brutalist,
        .scrapbook, .pressed, .riso, .papercut, .vinyl, .soundprint, .score, .frequency, .cinema, .contact, .explorer, .dream
    ]

    static let legacyCovers: [Self] = [.london, .nightStack, .verona, .seaCliffs, .oldStreet, .fourViews, .flowerPaper, .parisLights, .tripPrints, .pinkAlbum,
        .islandMail, .alpinePass, .sunsetBay, .filmLab, .coffeeLetter, .bluePorcelain, .matchaNote, .sakuraWindow, .cityPress, .violetGallery,
        .portPass, .desertPost, .metroMap, .polarDay, .botanyLab, .marketDay, .morningNews, .linenBook, .movieStub, .instantDate,
        .blueprint, .recordSleeve, .moonLetter, .indigoDye, .redSun, .bambooFold, .collageDuo, .triptych, .memphis, .museumTag,
        .boardingGate, .campPatch, .calendarDay, .honeyJar, .tvNight, .libraryLoan, .noren, .snowPost, .popPrint, .galleryArch]

    case voyage, film, everyday, nature, polaroid, journal, midnight, botanical, ticket, airmail, gallery, cassette
    case ukiyo, wabi, kissaten, seasons, paris, nouveau, deco, secret, swiss, bauhaus, editorial, brutalist, scrapbook, pressed, riso, papercut, vinyl, soundprint, score, frequency, cinema, contact, explorer, dream
    var id: String { rawValue }
    var title: String {
        switch self {
        case .voyage: String(localized: "復古旅行", bundle: EPInterfaceLanguage.bundle)
        case .film: String(localized: "底片回憶", bundle: EPInterfaceLanguage.bundle)
        case .everyday: String(localized: "溫柔日常", bundle: EPInterfaceLanguage.bundle)
        case .nature: String(localized: "自然風景", bundle: EPInterfaceLanguage.bundle)
        case .polaroid: String(localized: "拍立得時光", bundle: EPInterfaceLanguage.bundle)
        case .journal: String(localized: "旅人手帳", bundle: EPInterfaceLanguage.bundle)
        case .midnight: String(localized: "午夜電台", bundle: EPInterfaceLanguage.bundle)
        case .botanical: String(localized: "植物來信", bundle: EPInterfaceLanguage.bundle)
        case .ticket: String(localized: "單程回憶", bundle: EPInterfaceLanguage.bundle)
        case .airmail: String(localized: "航空郵件", bundle: EPInterfaceLanguage.bundle)
        case .gallery: String(localized: "留白藝廊", bundle: EPInterfaceLanguage.bundle)
        case .cassette: String(localized: "聲音卡帶", bundle: EPInterfaceLanguage.bundle)
        case .ukiyo: String(localized: "浮世之聲", bundle: EPInterfaceLanguage.bundle)
        case .wabi: String(localized: "侘寂時光", bundle: EPInterfaceLanguage.bundle)
        case .kissaten: String(localized: "昭和喫茶", bundle: EPInterfaceLanguage.bundle)
        case .seasons: String(localized: "四季來信", bundle: EPInterfaceLanguage.bundle)
        case .paris: String(localized: "巴黎書信", bundle: EPInterfaceLanguage.bundle)
        case .nouveau: String(localized: "花漾年代", bundle: EPInterfaceLanguage.bundle)
        case .deco: String(localized: "黃金年代", bundle: EPInterfaceLanguage.bundle)
        case .secret: String(localized: "時光密函", bundle: EPInterfaceLanguage.bundle)
        case .swiss: String(localized: "瑞士編排", bundle: EPInterfaceLanguage.bundle)
        case .bauhaus: String(localized: "包浩斯", bundle: EPInterfaceLanguage.bundle)
        case .editorial: String(localized: "生活誌", bundle: EPInterfaceLanguage.bundle)
        case .brutalist: String(localized: "粗獷印刷", bundle: EPInterfaceLanguage.bundle)
        case .scrapbook: String(localized: "旅行手帳", bundle: EPInterfaceLanguage.bundle)
        case .pressed: String(localized: "把花寄給你", bundle: EPInterfaceLanguage.bundle)
        case .riso: String(localized: "孔版印刷", bundle: EPInterfaceLanguage.bundle)
        case .papercut: String(localized: "紙上世界", bundle: EPInterfaceLanguage.bundle)
        case .vinyl: String(localized: "黑膠來信", bundle: EPInterfaceLanguage.bundle)
        case .soundprint: String(localized: "聲音指紋", bundle: EPInterfaceLanguage.bundle)
        case .score: String(localized: "生活樂譜", bundle: EPInterfaceLanguage.bundle)
        case .frequency: String(localized: "遠方頻率", bundle: EPInterfaceLanguage.bundle)
        case .cinema: String(localized: "人生電影", bundle: EPInterfaceLanguage.bundle)
        case .contact: String(localized: "底片檔案", bundle: EPInterfaceLanguage.bundle)
        case .explorer: String(localized: "世界採集", bundle: EPInterfaceLanguage.bundle)
        case .dream: String(localized: "朦朧記憶", bundle: EPInterfaceLanguage.bundle)
        case .met45434: String(localized: "神奈川浪花", bundle: EPInterfaceLanguage.bundle)
        case .met918311: String(localized: "沙丘獨行", bundle: EPInterfaceLanguage.bundle)
        case .met375808: String(localized: "杏桃花布", bundle: EPInterfaceLanguage.bundle)
        case .met339760: String(localized: "午夜月光", bundle: EPInterfaceLanguage.bundle)
        case .met655951: String(localized: "蝴蝶旅行", bundle: EPInterfaceLanguage.bundle)
        case .met333990: String(localized: "巴黎派對", bundle: EPInterfaceLanguage.bundle)
        case .met55285: String(localized: "遠望富士", bundle: EPInterfaceLanguage.bundle)
        case .met918306: String(localized: "森林手記", bundle: EPInterfaceLanguage.bundle)
        case .met436535: String(localized: "柏樹與風", bundle: EPInterfaceLanguage.bundle)
        case .met11145: String(localized: "麥田採集", bundle: EPInterfaceLanguage.bundle)
        case .met53192: String(localized: "山間吊橋", bundle: EPInterfaceLanguage.bundle)
        case .met459241: String(localized: "馬背旅人", bundle: EPInterfaceLanguage.bundle)
        case .met384022: String(localized: "嫩葉清晨", bundle: EPInterfaceLanguage.bundle)
        case .met437654: String(localized: "霓虹劇場", bundle: EPInterfaceLanguage.bundle)
        case .met334125: String(localized: "粉紅舞會", bundle: EPInterfaceLanguage.bundle)
        case .met336327: String(localized: "彩虹長廊", bundle: EPInterfaceLanguage.bundle)
        case .met37053: String(localized: "雪橋漫步", bundle: EPInterfaceLanguage.bundle)
        case .met918293: String(localized: "緋紅鳥語", bundle: EPInterfaceLanguage.bundle)
        case .met436528: String(localized: "鳶尾花", bundle: EPInterfaceLanguage.bundle)
        case .met459193: String(localized: "冬日林蔭", bundle: EPInterfaceLanguage.bundle)
        case .met55609: String(localized: "月夜廊下", bundle: EPInterfaceLanguage.bundle)
        case .met36722: String(localized: "枝頭紅花", bundle: EPInterfaceLanguage.bundle)
        case .met383485: String(localized: "藍莓森林", bundle: EPInterfaceLanguage.bundle)
        case .met11122: String(localized: "深海漂流", bundle: EPInterfaceLanguage.bundle)
        case .met715672: String(localized: "小小精靈", bundle: EPInterfaceLanguage.bundle)
        case .met459123: String(localized: "檸檬黃", bundle: EPInterfaceLanguage.bundle)
        case .met45283: String(localized: "春遊小鎮", bundle: EPInterfaceLanguage.bundle)
        case .met918304: String(localized: "秋日枝枒", bundle: EPInterfaceLanguage.bundle)
        case .met437998: String(localized: "林間小徑", bundle: EPInterfaceLanguage.bundle)
        case .met438015: String(localized: "河畔假期", bundle: EPInterfaceLanguage.bundle)
        case .met37196: String(localized: "江戶微風", bundle: EPInterfaceLanguage.bundle)
        case .met918307: String(localized: "一羽之間", bundle: EPInterfaceLanguage.bundle)
        case .met365338: String(localized: "靛紫藤蔓", bundle: EPInterfaceLanguage.bundle)
        case .met11125: String(localized: "逆光海岸", bundle: EPInterfaceLanguage.bundle)
        case .met715686: String(localized: "花園女孩", bundle: EPInterfaceLanguage.bundle)
        case .met436532: String(localized: "麥田肖像", bundle: EPInterfaceLanguage.bundle)
        case .met49931: String(localized: "海灣落日", bundle: EPInterfaceLanguage.bundle)
        case .met461548: String(localized: "烏鴉之詩", bundle: EPInterfaceLanguage.bundle)
        case .met436819: String(localized: "紫羅蘭夢", bundle: EPInterfaceLanguage.bundle)
        case .met437657: String(localized: "湖上暮色", bundle: EPInterfaceLanguage.bundle)
        case .met55281: String(localized: "櫻色山谷", bundle: EPInterfaceLanguage.bundle)
        case .met55587: String(localized: "岸邊停泊", bundle: EPInterfaceLanguage.bundle)
        case .met337071: String(localized: "石榴果園", bundle: EPInterfaceLanguage.bundle)
        case .met333817: String(localized: "夜色序曲", bundle: EPInterfaceLanguage.bundle)
        case .met366085: String(localized: "黑蝶圖鑑", bundle: EPInterfaceLanguage.bundle)
        case .met437835: String(localized: "午夜俱樂部", bundle: EPInterfaceLanguage.bundle)
        case .met53659: String(localized: "湖畔亭台", bundle: EPInterfaceLanguage.bundle)
        case .met461566: String(localized: "水邊飛羽", bundle: EPInterfaceLanguage.bundle)
        case .met437658: String(localized: "午後公園", bundle: EPInterfaceLanguage.bundle)
        case .met12116: String(localized: "樹下時光", bundle: EPInterfaceLanguage.bundle)
        case .web226924: String(localized: "椰影海岸", bundle: EPInterfaceLanguage.bundle)
        case .web310861: String(localized: "松林深處", bundle: EPInterfaceLanguage.bundle)
        case .web168919: String(localized: "午夜放映", bundle: EPInterfaceLanguage.bundle)
        case .web193036: String(localized: "薔薇手帖", bundle: EPInterfaceLanguage.bundle)
        case .web280234: String(localized: "月下狼影", bundle: EPInterfaceLanguage.bundle)
        case .web308723: String(localized: "城市剪影", bundle: EPInterfaceLanguage.bundle)
        case .web325241: String(localized: "橘子汽水", bundle: EPInterfaceLanguage.bundle)
        case .web307668: String(localized: "棒球少年", bundle: EPInterfaceLanguage.bundle)
        case .web314946: String(localized: "胡桃木肖像", bundle: EPInterfaceLanguage.bundle)
        case .web123025: String(localized: "熱帶萬花筒", bundle: EPInterfaceLanguage.bundle)
        case .web205823: String(localized: "雪夜小屋", bundle: EPInterfaceLanguage.bundle)
        case .web254289: String(localized: "焦糖負片", bundle: EPInterfaceLanguage.bundle)
        case .web183144: String(localized: "林間詩頁", bundle: EPInterfaceLanguage.bundle)
        case .web269920: String(localized: "藤花小徑", bundle: EPInterfaceLanguage.bundle)
        case .web275089: String(localized: "南瓜之夜", bundle: EPInterfaceLanguage.bundle)
        case .web267431: String(localized: "航空郵簡", bundle: EPInterfaceLanguage.bundle)
        case .web310749: String(localized: "環遊世界", bundle: EPInterfaceLanguage.bundle)
        case .web224557: String(localized: "糖果花園", bundle: EPInterfaceLanguage.bundle)
        case .web289222: String(localized: "黑角相簿", bundle: EPInterfaceLanguage.bundle)
        case .web161875: String(localized: "古典劇場", bundle: EPInterfaceLanguage.bundle)
        case .web310859: String(localized: "湖畔松針", bundle: EPInterfaceLanguage.bundle)
        case .web183554: String(localized: "攝影師的信", bundle: EPInterfaceLanguage.bundle)
        case .web191189: String(localized: "鳶尾花箋", bundle: EPInterfaceLanguage.bundle)
        case .web175704: String(localized: "紅白日記", bundle: EPInterfaceLanguage.bundle)
        case .web321320: String(localized: "紫藤夜曲", bundle: EPInterfaceLanguage.bundle)
        case .web282878: String(localized: "彩鉛派對", bundle: EPInterfaceLanguage.bundle)
        case .web347972: String(localized: "星夜花窗", bundle: EPInterfaceLanguage.bundle)
        case .web226917: String(localized: "沙漠日光", bundle: EPInterfaceLanguage.bundle)
        case .web276936: String(localized: "紅幕劇院", bundle: EPInterfaceLanguage.bundle)
        case .web194343: String(localized: "翡翠花鏡", bundle: EPInterfaceLanguage.bundle)
        case .web291004: String(localized: "葡萄藤拱門", bundle: EPInterfaceLanguage.bundle)
        case .web338418: String(localized: "金緞獎章", bundle: EPInterfaceLanguage.bundle)
        case .web308721: String(localized: "都會風景", bundle: EPInterfaceLanguage.bundle)
        case .web296293: String(localized: "金色藝廊", bundle: EPInterfaceLanguage.bundle)
        case .web188800: String(localized: "舊書剪頁", bundle: EPInterfaceLanguage.bundle)
        case .web297200: String(localized: "彩虹花環", bundle: EPInterfaceLanguage.bundle)
        case .web320448: String(localized: "花窗書信", bundle: EPInterfaceLanguage.bundle)
        case .web227730: String(localized: "秋葉小路", bundle: EPInterfaceLanguage.bundle)
        case .web290851: String(localized: "綠野方窗", bundle: EPInterfaceLanguage.bundle)
        case .web140395: String(localized: "藍色浪花", bundle: EPInterfaceLanguage.bundle)
        case .web169110: String(localized: "蜜蜂筆記", bundle: EPInterfaceLanguage.bundle)
        case .web338589: String(localized: "歐洲雕花", bundle: EPInterfaceLanguage.bundle)
        case .web304389: String(localized: "泡泡樂園", bundle: EPInterfaceLanguage.bundle)
        case .web270309: String(localized: "銀雕相冊", bundle: EPInterfaceLanguage.bundle)
        case .web232029: String(localized: "森林教堂", bundle: EPInterfaceLanguage.bundle)
        case .web49345: String(localized: "木色畫廊", bundle: EPInterfaceLanguage.bundle)
        case .web310487: String(localized: "指南針", bundle: EPInterfaceLanguage.bundle)
        case .web332593: String(localized: "花冠小誌", bundle: EPInterfaceLanguage.bundle)
        case .web268327: String(localized: "彩光沖印", bundle: EPInterfaceLanguage.bundle)
        case .web64213: String(localized: "海星藍", bundle: EPInterfaceLanguage.bundle)
        case .boardingGate: String(localized: "雲端登機證", bundle: EPInterfaceLanguage.bundle)
        case .campPatch: String(localized: "森林營地", bundle: EPInterfaceLanguage.bundle)
        case .calendarDay: String(localized: "日曆一頁", bundle: EPInterfaceLanguage.bundle)
        case .honeyJar: String(localized: "蜂蜜午茶", bundle: EPInterfaceLanguage.bundle)
        case .tvNight: String(localized: "午夜映像", bundle: EPInterfaceLanguage.bundle)
        case .libraryLoan: String(localized: "借書記憶", bundle: EPInterfaceLanguage.bundle)
        case .noren: String(localized: "暖簾小店", bundle: EPInterfaceLanguage.bundle)
        case .snowPost: String(localized: "雪國來信", bundle: EPInterfaceLanguage.bundle)
        case .popPrint: String(localized: "孔版雙色", bundle: EPInterfaceLanguage.bundle)
        case .galleryArch: String(localized: "拱廊光影", bundle: EPInterfaceLanguage.bundle)
        case .portPass: String(localized: "港口船票", bundle: EPInterfaceLanguage.bundle)
        case .desertPost: String(localized: "沙丘旅函", bundle: EPInterfaceLanguage.bundle)
        case .metroMap: String(localized: "地鐵日記", bundle: EPInterfaceLanguage.bundle)
        case .polarDay: String(localized: "極地白晝", bundle: EPInterfaceLanguage.bundle)
        case .botanyLab: String(localized: "植物標本", bundle: EPInterfaceLanguage.bundle)
        case .marketDay: String(localized: "週末市集", bundle: EPInterfaceLanguage.bundle)
        case .morningNews: String(localized: "晨間小報", bundle: EPInterfaceLanguage.bundle)
        case .linenBook: String(localized: "亞麻書頁", bundle: EPInterfaceLanguage.bundle)
        case .movieStub: String(localized: "戲院票根", bundle: EPInterfaceLanguage.bundle)
        case .instantDate: String(localized: "即影日誌", bundle: EPInterfaceLanguage.bundle)
        case .blueprint: String(localized: "藍曬印相", bundle: EPInterfaceLanguage.bundle)
        case .recordSleeve: String(localized: "唱片封套", bundle: EPInterfaceLanguage.bundle)
        case .moonLetter: String(localized: "月見便箋", bundle: EPInterfaceLanguage.bundle)
        case .indigoDye: String(localized: "藍染小紋", bundle: EPInterfaceLanguage.bundle)
        case .redSun: String(localized: "朝日畫帖", bundle: EPInterfaceLanguage.bundle)
        case .bambooFold: String(localized: "竹影折頁", bundle: EPInterfaceLanguage.bundle)
        case .collageDuo: String(localized: "黑白底片", bundle: EPInterfaceLanguage.bundle)
        case .triptych: String(localized: "留白藝廊", bundle: EPInterfaceLanguage.bundle)
        case .memphis: String(localized: "彩色構成", bundle: EPInterfaceLanguage.bundle)
        case .museumTag: String(localized: "美術館藏", bundle: EPInterfaceLanguage.bundle)
        case .london: String(localized: "倫敦橋畔", bundle: EPInterfaceLanguage.bundle)
        case .nightStack: String(localized: "夜景疊影", bundle: EPInterfaceLanguage.bundle)
        case .verona: String(localized: "義大利水彩", bundle: EPInterfaceLanguage.bundle)
        case .seaCliffs: String(localized: "海岸探險", bundle: EPInterfaceLanguage.bundle)
        case .oldStreet: String(localized: "懷舊老街", bundle: EPInterfaceLanguage.bundle)
        case .fourViews: String(localized: "磚紅風景", bundle: EPInterfaceLanguage.bundle)
        case .flowerPaper: String(localized: "手工花紙", bundle: EPInterfaceLanguage.bundle)
        case .parisLights: String(localized: "巴黎夜色", bundle: EPInterfaceLanguage.bundle)
        case .tripPrints: String(localized: "旅行拍立得", bundle: EPInterfaceLanguage.bundle)
        case .pinkAlbum: String(localized: "粉色相紙", bundle: EPInterfaceLanguage.bundle)
        case .islandMail: String(localized: "南島航空", bundle: EPInterfaceLanguage.bundle)
        case .alpinePass: String(localized: "山間車票", bundle: EPInterfaceLanguage.bundle)
        case .sunsetBay: String(localized: "落日海灣", bundle: EPInterfaceLanguage.bundle)
        case .filmLab: String(localized: "沖印暗房", bundle: EPInterfaceLanguage.bundle)
        case .coffeeLetter: String(localized: "咖啡小票", bundle: EPInterfaceLanguage.bundle)
        case .bluePorcelain: String(localized: "青花小景", bundle: EPInterfaceLanguage.bundle)
        case .matchaNote: String(localized: "抹茶小箋", bundle: EPInterfaceLanguage.bundle)
        case .sakuraWindow: String(localized: "櫻色窗景", bundle: EPInterfaceLanguage.bundle)
        case .cityPress: String(localized: "城市畫報", bundle: EPInterfaceLanguage.bundle)
        case .violetGallery: String(localized: "紫暮藝廊", bundle: EPInterfaceLanguage.bundle)
        }
    }
}

enum EPPalette: String, Codable, CaseIterable, Identifiable {
    case forest, ocean, rose, ochre, lavender, charcoal
    case kyoto, parisBook, seaside, nightRadio, showa, frenchGarden, autumn, iceland, artGallery, sunset, forestPost, risoInk, cherry, cobalt, terracotta, lemon, plum, sand
    var id: String { rawValue }
    var title: String {
        switch self {
        case .forest: String(localized: "森林綠", bundle: EPInterfaceLanguage.bundle)
        case .ocean: String(localized: "海鹽藍", bundle: EPInterfaceLanguage.bundle)
        case .rose: String(localized: "乾燥玫瑰", bundle: EPInterfaceLanguage.bundle)
        case .ochre: String(localized: "焦糖奶油", bundle: EPInterfaceLanguage.bundle)
        case .lavender: String(localized: "暮色紫", bundle: EPInterfaceLanguage.bundle)
        case .charcoal: String(localized: "黑白墨色", bundle: EPInterfaceLanguage.bundle)
        case .kyoto: String(localized: "京都午後", bundle: EPInterfaceLanguage.bundle)
        case .parisBook: String(localized: "巴黎書店", bundle: EPInterfaceLanguage.bundle)
        case .seaside: String(localized: "海邊來信", bundle: EPInterfaceLanguage.bundle)
        case .nightRadio: String(localized: "夜色金箔", bundle: EPInterfaceLanguage.bundle)
        case .showa: String(localized: "昭和復古", bundle: EPInterfaceLanguage.bundle)
        case .frenchGarden: String(localized: "法式花園", bundle: EPInterfaceLanguage.bundle)
        case .autumn: String(localized: "秋日手帳", bundle: EPInterfaceLanguage.bundle)
        case .iceland: String(localized: "冰島旅行", bundle: EPInterfaceLanguage.bundle)
        case .artGallery: String(localized: "藝術藝廊", bundle: EPInterfaceLanguage.bundle)
        case .sunset: String(localized: "夕陽電影", bundle: EPInterfaceLanguage.bundle)
        case .forestPost: String(localized: "森林郵局", bundle: EPInterfaceLanguage.bundle)
        case .risoInk: String(localized: "孔版印刷", bundle: EPInterfaceLanguage.bundle)
        case .cherry: String(localized: "櫻花信箋", bundle: EPInterfaceLanguage.bundle)
        case .cobalt: String(localized: "鈷藍工房", bundle: EPInterfaceLanguage.bundle)
        case .terracotta: String(localized: "陶土午後", bundle: EPInterfaceLanguage.bundle)
        case .lemon: String(localized: "檸檬日光", bundle: EPInterfaceLanguage.bundle)
        case .plum: String(localized: "梅子汽水", bundle: EPInterfaceLanguage.bundle)
        case .sand: String(localized: "沙丘旅人", bundle: EPInterfaceLanguage.bundle)
        }
    }
}

enum EPCardTypeface: String, Codable, CaseIterable, Identifiable {
    case editorial, rounded, typewriter, modern, humanist, classic, slanted, poster, airy, technical
    var id: String { rawValue }
    var title: String {
        switch self { case .editorial: String(localized: "經典襯線", bundle: EPInterfaceLanguage.bundle); case .rounded: String(localized: "溫柔圓體", bundle: EPInterfaceLanguage.bundle); case .typewriter: String(localized: "打字機", bundle: EPInterfaceLanguage.bundle); case .modern: String(localized: "瑞士黑體", bundle: EPInterfaceLanguage.bundle); case .humanist: String(localized: "人文圓體", bundle: EPInterfaceLanguage.bundle); case .classic: String(localized: "古典書信", bundle: EPInterfaceLanguage.bundle); case .slanted: String(localized: "傾斜手稿", bundle: EPInterfaceLanguage.bundle); case .poster: String(localized: "海報大標", bundle: EPInterfaceLanguage.bundle); case .airy: String(localized: "輕盈書頁", bundle: EPInterfaceLanguage.bundle); case .technical: String(localized: "檔案編碼", bundle: EPInterfaceLanguage.bundle) }
    }
}

enum EPPhotoFilter: String, Codable, CaseIterable, Identifiable {
    case original, monochrome, warm, cool, faded, noir, sepia, blush, moss, silver, amber, cinema
    var id: String { rawValue }
    var title: String {
        switch self { case .original: String(localized: "原色", bundle: EPInterfaceLanguage.bundle); case .monochrome: String(localized: "黑白", bundle: EPInterfaceLanguage.bundle); case .warm: String(localized: "暖日", bundle: EPInterfaceLanguage.bundle); case .cool: String(localized: "冷霧", bundle: EPInterfaceLanguage.bundle); case .faded: String(localized: "褪色", bundle: EPInterfaceLanguage.bundle); case .noir: String(localized: "暗房", bundle: EPInterfaceLanguage.bundle); case .sepia: String(localized: "舊信", bundle: EPInterfaceLanguage.bundle); case .blush: String(localized: "粉霧", bundle: EPInterfaceLanguage.bundle); case .moss: String(localized: "苔綠", bundle: EPInterfaceLanguage.bundle); case .silver: String(localized: "銀鹽", bundle: EPInterfaceLanguage.bundle); case .amber: String(localized: "琥珀", bundle: EPInterfaceLanguage.bundle); case .cinema: String(localized: "電影", bundle: EPInterfaceLanguage.bundle) }
    }
}

enum EPStampMotif: String, Codable, CaseIterable, Identifiable {
    case wave, heart, leaf, moon, airplane, music
    case post01, post02, post03, post04, post05, post06, post07, post08, post09, post10, post11, post12, post13, post14, post15, post16, post17, post18, post19, post20, post21, post22, post23, post24, post25, post26, post27, post28, post29, post30, post31, post32, post33, post34, post35, post36, post37, post38, post39, post40, post41, post42, post43, post44, post45, post46, post47, post48, post49, post50, post51, post52, post53, post54
    var id: String { rawValue }
    var symbol: String {
        switch self {
        case .wave: "waveform"; case .heart: "heart.fill"; case .leaf: "leaf.fill"
        case .moon: "moon.stars.fill"; case .airplane: "airplane"; case .music: "music.note"
        case .post01: "sun.max"
        case .post02: "cloud.rain"
        case .post03: "snowflake"
        case .post04: "wind"
        case .post05: "flame"
        case .post06: "drop"
        case .post07: "mountain.2"
        case .post08: "tree"
        case .post09: "water.waves"
        case .post10: "sparkles"
        case .post11: "star"
        case .post12: "globe.asia.australia"
        case .post13: "tram"
        case .post14: "train.side.front.car"
        case .post15: "bicycle"
        case .post16: "sailboat"
        case .post17: "ferry"
        case .post18: "backpack"
        case .post19: "camera"
        case .post20: "map"
        case .post21: "tent"
        case .post22: "binoculars"
        case .post23: "cup.and.saucer"
        case .post24: "birthday.cake"
        case .post25: "gift"
        case .post26: "balloon"
        case .post27: "cat"
        case .post28: "dog"
        case .post29: "bird"
        case .post30: "fish"
        case .post31: "pawprint"
        case .post32: "tortoise"
        case .post33: "leaf.circle"
        case .post34: "ladybug"
        case .post35: "hare"
        case .post36: "ant"
        case .post37: "camera.macro"
        case .post38: "leaf"
        case .post39: "carrot"
        case .post40: "carrot"
        case .post41: "moon"
        case .post42: "sparkle"
        case .post43: "sun.haze"
        case .post44: "cloud.moon"
        case .post45: "bolt"
        case .post46: "headphones"
        case .post47: "radio"
        case .post48: "opticaldisc"
        case .post49: "pianokeys"
        case .post50: "guitars"
        case .post51: "envelope"
        case .post52: "paperplane"
        case .post53: "hands.clap"
        case .post54: "heart.circle"
        }
    }
    var title: String {
        switch self { case .wave: String(localized: "聲音", bundle: EPInterfaceLanguage.bundle); case .heart: String(localized: "心意", bundle: EPInterfaceLanguage.bundle); case .leaf: String(localized: "自然", bundle: EPInterfaceLanguage.bundle); case .moon: String(localized: "月光", bundle: EPInterfaceLanguage.bundle); case .airplane: String(localized: "遠方", bundle: EPInterfaceLanguage.bundle); case .music: String(localized: "旋律", bundle: EPInterfaceLanguage.bundle)
        case .post01: String(localized: "郵票 \("07")", bundle: EPInterfaceLanguage.bundle)
        case .post02: String(localized: "郵票 \("08")", bundle: EPInterfaceLanguage.bundle)
        case .post03: String(localized: "郵票 \("09")", bundle: EPInterfaceLanguage.bundle)
        case .post04: String(localized: "郵票 \("10")", bundle: EPInterfaceLanguage.bundle)
        case .post05: String(localized: "郵票 \("11")", bundle: EPInterfaceLanguage.bundle)
        case .post06: String(localized: "郵票 \("12")", bundle: EPInterfaceLanguage.bundle)
        case .post07: String(localized: "郵票 \("13")", bundle: EPInterfaceLanguage.bundle)
        case .post08: String(localized: "郵票 \("14")", bundle: EPInterfaceLanguage.bundle)
        case .post09: String(localized: "郵票 \("15")", bundle: EPInterfaceLanguage.bundle)
        case .post10: String(localized: "郵票 \("16")", bundle: EPInterfaceLanguage.bundle)
        case .post11: String(localized: "郵票 \("17")", bundle: EPInterfaceLanguage.bundle)
        case .post12: String(localized: "郵票 \("18")", bundle: EPInterfaceLanguage.bundle)
        case .post13: String(localized: "郵票 \("19")", bundle: EPInterfaceLanguage.bundle)
        case .post14: String(localized: "郵票 \("20")", bundle: EPInterfaceLanguage.bundle)
        case .post15: String(localized: "郵票 \("21")", bundle: EPInterfaceLanguage.bundle)
        case .post16: String(localized: "郵票 \("22")", bundle: EPInterfaceLanguage.bundle)
        case .post17: String(localized: "郵票 \("23")", bundle: EPInterfaceLanguage.bundle)
        case .post18: String(localized: "郵票 \("24")", bundle: EPInterfaceLanguage.bundle)
        case .post19: String(localized: "郵票 \("25")", bundle: EPInterfaceLanguage.bundle)
        case .post20: String(localized: "郵票 \("26")", bundle: EPInterfaceLanguage.bundle)
        case .post21: String(localized: "郵票 \("27")", bundle: EPInterfaceLanguage.bundle)
        case .post22: String(localized: "郵票 \("28")", bundle: EPInterfaceLanguage.bundle)
        case .post23: String(localized: "郵票 \("29")", bundle: EPInterfaceLanguage.bundle)
        case .post24: String(localized: "郵票 \("30")", bundle: EPInterfaceLanguage.bundle)
        case .post25: String(localized: "郵票 \("31")", bundle: EPInterfaceLanguage.bundle)
        case .post26: String(localized: "郵票 \("32")", bundle: EPInterfaceLanguage.bundle)
        case .post27: String(localized: "郵票 \("33")", bundle: EPInterfaceLanguage.bundle)
        case .post28: String(localized: "郵票 \("34")", bundle: EPInterfaceLanguage.bundle)
        case .post29: String(localized: "郵票 \("35")", bundle: EPInterfaceLanguage.bundle)
        case .post30: String(localized: "郵票 \("36")", bundle: EPInterfaceLanguage.bundle)
        case .post31: String(localized: "郵票 \("37")", bundle: EPInterfaceLanguage.bundle)
        case .post32: String(localized: "郵票 \("38")", bundle: EPInterfaceLanguage.bundle)
        case .post33: String(localized: "郵票 \("39")", bundle: EPInterfaceLanguage.bundle)
        case .post34: String(localized: "郵票 \("40")", bundle: EPInterfaceLanguage.bundle)
        case .post35: String(localized: "郵票 \("41")", bundle: EPInterfaceLanguage.bundle)
        case .post36: String(localized: "郵票 \("42")", bundle: EPInterfaceLanguage.bundle)
        case .post37: String(localized: "郵票 \("43")", bundle: EPInterfaceLanguage.bundle)
        case .post38: String(localized: "郵票 \("44")", bundle: EPInterfaceLanguage.bundle)
        case .post39: String(localized: "郵票 \("45")", bundle: EPInterfaceLanguage.bundle)
        case .post40: String(localized: "郵票 \("46")", bundle: EPInterfaceLanguage.bundle)
        case .post41: String(localized: "郵票 \("47")", bundle: EPInterfaceLanguage.bundle)
        case .post42: String(localized: "郵票 \("48")", bundle: EPInterfaceLanguage.bundle)
        case .post43: String(localized: "郵票 \("49")", bundle: EPInterfaceLanguage.bundle)
        case .post44: String(localized: "郵票 \("50")", bundle: EPInterfaceLanguage.bundle)
        case .post45: String(localized: "郵票 \("51")", bundle: EPInterfaceLanguage.bundle)
        case .post46: String(localized: "郵票 \("52")", bundle: EPInterfaceLanguage.bundle)
        case .post47: String(localized: "郵票 \("53")", bundle: EPInterfaceLanguage.bundle)
        case .post48: String(localized: "郵票 \("54")", bundle: EPInterfaceLanguage.bundle)
        case .post49: String(localized: "郵票 \("55")", bundle: EPInterfaceLanguage.bundle)
        case .post50: String(localized: "郵票 \("56")", bundle: EPInterfaceLanguage.bundle)
        case .post51: String(localized: "郵票 \("57")", bundle: EPInterfaceLanguage.bundle)
        case .post52: String(localized: "郵票 \("58")", bundle: EPInterfaceLanguage.bundle)
        case .post53: String(localized: "郵票 \("59")", bundle: EPInterfaceLanguage.bundle)
        case .post54: String(localized: "郵票 \("60")", bundle: EPInterfaceLanguage.bundle)
        }
    }
}

enum EPCardSticker: String, Codable, CaseIterable, Identifiable {
    case none, heart, sparkle, flower, music, airplane
    case mark01, mark02, mark03, mark04, mark05, mark06, mark07, mark08, mark09, mark10, mark11, mark12, mark13, mark14, mark15, mark16, mark17, mark18, mark19, mark20, mark21, mark22, mark23, mark24, mark25, mark26, mark27, mark28, mark29, mark30, mark31, mark32, mark33, mark34, mark35, mark36, mark37, mark38, mark39, mark40, mark41, mark42, mark43, mark44, mark45, mark46, mark47, mark48, mark49, mark50, mark51, mark52, mark53, mark54, mark55, mark56, mark57, mark58, mark59, mark60, mark61, mark62, mark63, mark64, mark65, mark66, mark67, mark68, mark69, mark70, mark71, mark72, mark73, mark74
    var id: String { rawValue }
    var symbol: String {
        switch self { case .none: "circle.slash"; case .heart: "heart"; case .sparkle: "sparkles"; case .flower: "camera.macro"; case .music: "music.note"; case .airplane: "paperplane"
        case .mark01: "sun.max"
        case .mark02: "cloud"
        case .mark03: "cloud.rain"
        case .mark04: "snowflake"
        case .mark05: "wind"
        case .mark06: "flame"
        case .mark07: "drop"
        case .mark08: "moon"
        case .mark09: "star"
        case .mark10: "sparkles"
        case .mark11: "rainbow"
        case .mark12: "cloud.sun"
        case .mark13: "mountain.2"
        case .mark14: "tree"
        case .mark15: "leaf"
        case .mark16: "camera.macro"
        case .mark17: "carrot"
        case .mark18: "carrot"
        case .mark19: "carrot"
        case .mark20: "carrot"
        case .mark21: "water.waves"
        case .mark22: "sailboat"
        case .mark23: "ferry"
        case .mark24: "airplane"
        case .mark25: "tram"
        case .mark26: "train.side.front.car"
        case .mark27: "bicycle"
        case .mark28: "car"
        case .mark29: "bus"
        case .mark30: "backpack"
        case .mark31: "map"
        case .mark32: "globe"
        case .mark33: "binoculars"
        case .mark34: "tent"
        case .mark35: "camera"
        case .mark36: "photo"
        case .mark37: "book"
        case .mark38: "pencil"
        case .mark39: "paperclip"
        case .mark40: "scissors"
        case .mark41: "envelope"
        case .mark42: "envelope.open"
        case .mark43: "paperplane"
        case .mark44: "heart"
        case .mark45: "heart.circle"
        case .mark46: "hands.clap"
        case .mark47: "gift"
        case .mark48: "birthday.cake"
        case .mark49: "balloon"
        case .mark50: "cup.and.saucer"
        case .mark51: "fork.knife"
        case .mark52: "wineglass"
        case .mark53: "mug"
        case .mark54: "takeoutbag.and.cup.and.straw"
        case .mark55: "cat"
        case .mark56: "dog"
        case .mark57: "bird"
        case .mark58: "fish"
        case .mark59: "pawprint"
        case .mark60: "tortoise"
        case .mark61: "hare"
        case .mark62: "leaf.circle"
        case .mark63: "ladybug"
        case .mark64: "ant"
        case .mark65: "headphones"
        case .mark66: "music.note"
        case .mark67: "radio"
        case .mark68: "opticaldisc"
        case .mark69: "pianokeys"
        case .mark70: "guitars"
        case .mark71: "mic"
        case .mark72: "waveform"
        case .mark73: "record.circle"
        case .mark74: "sparkle"
        }
    }
    var title: String {
        switch self { case .none: String(localized: "無", bundle: EPInterfaceLanguage.bundle); case .heart: String(localized: "愛心", bundle: EPInterfaceLanguage.bundle); case .sparkle: String(localized: "星光", bundle: EPInterfaceLanguage.bundle); case .flower: String(localized: "小花", bundle: EPInterfaceLanguage.bundle); case .music: String(localized: "音符", bundle: EPInterfaceLanguage.bundle); case .airplane: String(localized: "紙飛機", bundle: EPInterfaceLanguage.bundle)
        case .mark01: String(localized: "圖章 \("06")", bundle: EPInterfaceLanguage.bundle)
        case .mark02: String(localized: "圖章 \("07")", bundle: EPInterfaceLanguage.bundle)
        case .mark03: String(localized: "圖章 \("08")", bundle: EPInterfaceLanguage.bundle)
        case .mark04: String(localized: "圖章 \("09")", bundle: EPInterfaceLanguage.bundle)
        case .mark05: String(localized: "圖章 \("10")", bundle: EPInterfaceLanguage.bundle)
        case .mark06: String(localized: "圖章 \("11")", bundle: EPInterfaceLanguage.bundle)
        case .mark07: String(localized: "圖章 \("12")", bundle: EPInterfaceLanguage.bundle)
        case .mark08: String(localized: "圖章 \("13")", bundle: EPInterfaceLanguage.bundle)
        case .mark09: String(localized: "圖章 \("14")", bundle: EPInterfaceLanguage.bundle)
        case .mark10: String(localized: "圖章 \("15")", bundle: EPInterfaceLanguage.bundle)
        case .mark11: String(localized: "圖章 \("16")", bundle: EPInterfaceLanguage.bundle)
        case .mark12: String(localized: "圖章 \("17")", bundle: EPInterfaceLanguage.bundle)
        case .mark13: String(localized: "圖章 \("18")", bundle: EPInterfaceLanguage.bundle)
        case .mark14: String(localized: "圖章 \("19")", bundle: EPInterfaceLanguage.bundle)
        case .mark15: String(localized: "圖章 \("20")", bundle: EPInterfaceLanguage.bundle)
        case .mark16: String(localized: "圖章 \("21")", bundle: EPInterfaceLanguage.bundle)
        case .mark17: String(localized: "圖章 \("22")", bundle: EPInterfaceLanguage.bundle)
        case .mark18: String(localized: "圖章 \("23")", bundle: EPInterfaceLanguage.bundle)
        case .mark19: String(localized: "圖章 \("24")", bundle: EPInterfaceLanguage.bundle)
        case .mark20: String(localized: "圖章 \("25")", bundle: EPInterfaceLanguage.bundle)
        case .mark21: String(localized: "圖章 \("26")", bundle: EPInterfaceLanguage.bundle)
        case .mark22: String(localized: "圖章 \("27")", bundle: EPInterfaceLanguage.bundle)
        case .mark23: String(localized: "圖章 \("28")", bundle: EPInterfaceLanguage.bundle)
        case .mark24: String(localized: "圖章 \("29")", bundle: EPInterfaceLanguage.bundle)
        case .mark25: String(localized: "圖章 \("30")", bundle: EPInterfaceLanguage.bundle)
        case .mark26: String(localized: "圖章 \("31")", bundle: EPInterfaceLanguage.bundle)
        case .mark27: String(localized: "圖章 \("32")", bundle: EPInterfaceLanguage.bundle)
        case .mark28: String(localized: "圖章 \("33")", bundle: EPInterfaceLanguage.bundle)
        case .mark29: String(localized: "圖章 \("34")", bundle: EPInterfaceLanguage.bundle)
        case .mark30: String(localized: "圖章 \("35")", bundle: EPInterfaceLanguage.bundle)
        case .mark31: String(localized: "圖章 \("36")", bundle: EPInterfaceLanguage.bundle)
        case .mark32: String(localized: "圖章 \("37")", bundle: EPInterfaceLanguage.bundle)
        case .mark33: String(localized: "圖章 \("38")", bundle: EPInterfaceLanguage.bundle)
        case .mark34: String(localized: "圖章 \("39")", bundle: EPInterfaceLanguage.bundle)
        case .mark35: String(localized: "圖章 \("40")", bundle: EPInterfaceLanguage.bundle)
        case .mark36: String(localized: "圖章 \("41")", bundle: EPInterfaceLanguage.bundle)
        case .mark37: String(localized: "圖章 \("42")", bundle: EPInterfaceLanguage.bundle)
        case .mark38: String(localized: "圖章 \("43")", bundle: EPInterfaceLanguage.bundle)
        case .mark39: String(localized: "圖章 \("44")", bundle: EPInterfaceLanguage.bundle)
        case .mark40: String(localized: "圖章 \("45")", bundle: EPInterfaceLanguage.bundle)
        case .mark41: String(localized: "圖章 \("46")", bundle: EPInterfaceLanguage.bundle)
        case .mark42: String(localized: "圖章 \("47")", bundle: EPInterfaceLanguage.bundle)
        case .mark43: String(localized: "圖章 \("48")", bundle: EPInterfaceLanguage.bundle)
        case .mark44: String(localized: "圖章 \("49")", bundle: EPInterfaceLanguage.bundle)
        case .mark45: String(localized: "圖章 \("50")", bundle: EPInterfaceLanguage.bundle)
        case .mark46: String(localized: "圖章 \("51")", bundle: EPInterfaceLanguage.bundle)
        case .mark47: String(localized: "圖章 \("52")", bundle: EPInterfaceLanguage.bundle)
        case .mark48: String(localized: "圖章 \("53")", bundle: EPInterfaceLanguage.bundle)
        case .mark49: String(localized: "圖章 \("54")", bundle: EPInterfaceLanguage.bundle)
        case .mark50: String(localized: "圖章 \("55")", bundle: EPInterfaceLanguage.bundle)
        case .mark51: String(localized: "圖章 \("56")", bundle: EPInterfaceLanguage.bundle)
        case .mark52: String(localized: "圖章 \("57")", bundle: EPInterfaceLanguage.bundle)
        case .mark53: String(localized: "圖章 \("58")", bundle: EPInterfaceLanguage.bundle)
        case .mark54: String(localized: "圖章 \("59")", bundle: EPInterfaceLanguage.bundle)
        case .mark55: String(localized: "圖章 \("60")", bundle: EPInterfaceLanguage.bundle)
        case .mark56: String(localized: "圖章 \("61")", bundle: EPInterfaceLanguage.bundle)
        case .mark57: String(localized: "圖章 \("62")", bundle: EPInterfaceLanguage.bundle)
        case .mark58: String(localized: "圖章 \("63")", bundle: EPInterfaceLanguage.bundle)
        case .mark59: String(localized: "圖章 \("64")", bundle: EPInterfaceLanguage.bundle)
        case .mark60: String(localized: "圖章 \("65")", bundle: EPInterfaceLanguage.bundle)
        case .mark61: String(localized: "圖章 \("66")", bundle: EPInterfaceLanguage.bundle)
        case .mark62: String(localized: "圖章 \("67")", bundle: EPInterfaceLanguage.bundle)
        case .mark63: String(localized: "圖章 \("68")", bundle: EPInterfaceLanguage.bundle)
        case .mark64: String(localized: "圖章 \("69")", bundle: EPInterfaceLanguage.bundle)
        case .mark65: String(localized: "圖章 \("70")", bundle: EPInterfaceLanguage.bundle)
        case .mark66: String(localized: "圖章 \("71")", bundle: EPInterfaceLanguage.bundle)
        case .mark67: String(localized: "圖章 \("72")", bundle: EPInterfaceLanguage.bundle)
        case .mark68: String(localized: "圖章 \("73")", bundle: EPInterfaceLanguage.bundle)
        case .mark69: String(localized: "圖章 \("74")", bundle: EPInterfaceLanguage.bundle)
        case .mark70: String(localized: "圖章 \("75")", bundle: EPInterfaceLanguage.bundle)
        case .mark71: String(localized: "圖章 \("76")", bundle: EPInterfaceLanguage.bundle)
        case .mark72: String(localized: "圖章 \("77")", bundle: EPInterfaceLanguage.bundle)
        case .mark73: String(localized: "圖章 \("78")", bundle: EPInterfaceLanguage.bundle)
        case .mark74: String(localized: "圖章 \("79")", bundle: EPInterfaceLanguage.bundle)
        }
    }
}

enum EPPhotoFrame: String, Codable, CaseIterable, Identifiable {
    case plain, white, black, gold, doubleLine, dashed
    var id: String { rawValue }

    var title: String {
        switch self {
        case .plain: String(localized: "無框", bundle: EPInterfaceLanguage.bundle)
        case .white: String(localized: "白框", bundle: EPInterfaceLanguage.bundle)
        case .black: String(localized: "黑框", bundle: EPInterfaceLanguage.bundle)
        case .gold: String(localized: "霧金", bundle: EPInterfaceLanguage.bundle)
        case .doubleLine: String(localized: "雙線", bundle: EPInterfaceLanguage.bundle)
        case .dashed: String(localized: "縫線", bundle: EPInterfaceLanguage.bundle)
        }
    }
}

struct EPCardDesign: Codable, Equatable {
    var palette = EPPalette.forest
    var usesCustomPalette: Bool?

    mutating func applyPalette(_ choice: EPPalette) {
        palette = choice
        usesCustomPalette = true
    }
    var typeface = EPCardTypeface.editorial
    var fontName: String?
    var filter = EPPhotoFilter.original
    var stamp = EPStampMotif.wave
    var sticker = EPCardSticker.none
    var caption = ""
    var centered = false
    var showDate = true
    var showPlace = true
    var showWaveform = true
    var showStamp = true
    var ruledBack = true
    var photoFrame: EPPhotoFrame?
    var photoZoom: Double?
    var photoX = 0.0
    var photoY = 0.0
    var studio: EPStudioOptions?

    var isValid: Bool {
        caption.count <= 60 && (1...4).contains(photoZoom ?? 1) && photoX.isFinite && photoY.isFinite && abs(photoX) <= 1 && abs(photoY) <= 1 && (studio?.isValid ?? true)
    }

    static func preset(for template: EPTemplate) -> Self {
        var value = Self()
        switch template {
        case .voyage:
            value.palette = .seaside
            value.stamp = .airplane
        case .airmail:
            value.palette = .parisBook
            value.typeface = .typewriter
            value.stamp = .airplane
        case .film: value.palette = .charcoal; value.typeface = .typewriter; value.filter = .monochrome
        case .everyday: value.palette = .rose; value.typeface = .rounded; value.stamp = .heart
        case .nature:
            value.palette = .forestPost
            value.stamp = .leaf
        case .botanical:
            value.palette = .frenchGarden
            value.stamp = .leaf
            value.centered = true
        case .polaroid: value.palette = .artGallery; value.centered = true; value.showStamp = false
        case .journal: value.palette = .autumn; value.typeface = .typewriter
        case .midnight: value.palette = .lavender; value.stamp = .moon
        case .ticket: value.palette = .iceland; value.typeface = .typewriter; value.showStamp = false
        case .gallery: value.palette = .charcoal; value.showStamp = false; value.showWaveform = false; value.centered = true
        case .cassette: value.palette = .rose; value.stamp = .music; value.typeface = .typewriter; value.showStamp = false
        default: value = EPStudioPresets.design(for: template)
        }
        return value
    }
}

struct EPPhotoCrop: Codable, Equatable {
    var x = 0.0
    var y = 0.0
    var zoom: Double?

    init() {}

    init(_ design: EPCardDesign) {
        x = design.photoX
        y = design.photoY
        zoom = design.photoZoom
    }

    func apply(to design: inout EPCardDesign) {
        design.photoX = x
        design.photoY = y
        design.photoZoom = zoom
    }
}

struct EPCard: Codable, Identifiable, Equatable {
    var id = UUID().uuidString
    var title = ""
    var message = ""
    var sender = ""
    var recipient = ""
    var place = ""
    var category = "日常"
    var soundDescription = ""
    var template = EPTemplate.voyage
    var design: EPCardDesign?
    var createdAt = Date()
    var audioFile: String?
    var imageFile: String?
    var usePhotoStamp: Bool?
    var widgetAllowed: Bool?
    func canAppearInWidget(uid: String?) -> Bool {
        widgetAllowed != false && !isDemo && !isLocked && (accountId == nil || accountId == uid) &&
        (kind == .memory || kind == .capsule)
    }
    var validatedArtworkSamples: [Double]? {
        guard waveform.count == 120, waveform.allSatisfy({ $0.isFinite && (0...1).contains($0) }) else { return nil }
        return waveform
    }
    var albumPhotos: [Data]?
    static let photoLimit = 12
    var albumCrops: [EPPhotoCrop]?

    var extraCrops: [EPPhotoCrop] {
        let count = albumPhotos?.count ?? 0
        var values = Array((albumCrops ?? []).prefix(count))
        values.append(contentsOf: repeatElement(EPPhotoCrop(), count: count - values.count))
        return values
    }

    func displayingPhoto(_ page: Int) -> EPCard {
        guard page > 0, let photos = albumPhotos, photos.indices.contains(page - 1) else { return self }
        var copy = self
        var design = cardDesign
        extraCrops[page - 1].apply(to: &design)
        copy.design = design
        return copy
    }

    mutating func updatePhotoDesign(_ edited: EPCardDesign, page: Int) {
        guard page > 0, let photos = albumPhotos, photos.indices.contains(page - 1) else {
            design = edited
            return
        }
        var values = extraCrops
        values[page - 1] = EPPhotoCrop(edited)
        albumCrops = values
        var shared = edited
        EPPhotoCrop(cardDesign).apply(to: &shared)
        design = shared
    }
    var duration = 0.0
    var waveform: [Double] = []
    var kind = EPKind.draft
    var unlockAt: Date?
    var privateCity: String?
    var latitude: Double?
    var longitude: Double?
    var favorite = false
    var openedAt: Date?
    var versionId: String?
    var shareId: String?
    var shareCode: String?
    var expiresAt: Date?
    var receiptId: String?
    var accountId: String?
    var deliveryStatus = ""
    var isDemo = false
    var replyTo: String?

    var cardDesign: EPCardDesign { if let design, design.isValid { design } else { .preset(for: template) } }
    var displayTitle: String { title.isEmpty ? String(localized: "尚未命名的聲音", bundle: EPInterfaceLanguage.bundle) : title }
    var isLocked: Bool {
        (kind == .capsule && (unlockAt ?? .distantPast) > .now) ||
        (receiptId?.hasPrefix("google-") == true && openedAt == nil)
    }
    var hasSound: Bool { audioFile != nil || duration > 0 }
    var needsMediaDownload: Bool {
        versionId != nil && (duration > 0 ? audioFile == nil : imageFile == nil && mediaDownloaded != true)
    }
    var mediaDownloaded: Bool?
    var isReady: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        title.count <= 40 && message.count <= 500 &&
        sender.count <= 20 && recipient.count <= 20 && place.count <= 40 &&
        soundDescription.count <= 200 && Self.categories.contains(category) &&
        waveform.count <= 600 && waveform.allSatisfy({ $0.isFinite && $0 >= 0 && $0 <= 1 }) &&
        (design?.isValid ?? true) &&
        ((audioFile == nil && duration == 0 && waveform.isEmpty) ||
         (audioFile != nil && duration.isFinite && duration >= 1 && duration <= 60.1))
    }
    static let categories = ["日常", "旅行", "家鄉", "青春", "陪伴", "想念"]
}

struct EPCollectionSearch {
    private let terms: [String]
    private let calendar: Calendar

    init(_ input: String, calendar: Calendar = .current) {
        self.calendar = calendar
        terms = input.split(whereSeparator: { $0.isWhitespace }).map { Self.normalize(String($0)) }
    }

    private static func normalize(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive],
                     locale: Locale(identifier: "en_US_POSIX"))
            .replacingOccurrences(of: "臺", with: "台")
    }

    func matches(_ card: EPCard, categoryLabel: String = "") -> Bool {
        guard !terms.isEmpty else { return true }
        var fields = [card.title]
        if !card.isLocked {
            fields += [card.message, card.place, card.privateCity ?? "", card.sender, card.recipient,
                       card.soundDescription, card.category, categoryLabel]
            let date = calendar.dateComponents([.year, .month, .day], from: card.createdAt)
            if let year = date.year, let month = date.month, let day = date.day {
                fields.append(String(format: "%04d-%02d-%02d", year, month, day))
                fields.append("\(year)年\(month)月\(day)日")
            }
        }
        let content = Self.normalize(fields.joined(separator: "\n"))
        return terms.allSatisfy { content.contains($0) }
    }
}

extension EPCard {
    // Only transient drawing values have safe defaults. Never fabricate dates or audio lengths.
    var preparedForWriting: EPCard {
        var copy = self
        if var design {
            if !design.photoX.isFinite { design.photoX = 0 }
            if !design.photoY.isFinite { design.photoY = 0 }
            if design.photoZoom?.isFinite == false { design.photoZoom = nil }
            if var studio = design.studio {
                let controls: [WritableKeyPath<EPStudioOptions, Double?>] = [
                    \.headingSize, \.warmth, \.exposure, \.photoOpacity, \.stampScale, \.stampAngle,
                    \.waveWeight, \.gradientAngle
                ]
                for key in controls where studio[keyPath: key]?.isFinite == false {
                    studio[keyPath: key] = nil
                }
                if !studio.tracking.isFinite { studio.tracking = 0 }
                if !studio.lineSpacing.isFinite { studio.lineSpacing = 5 }
                if !studio.grain.isFinite { studio.grain = 0.08 }
                for i in studio.layers.indices {
                    var layer = studio.layers[i]
                    if !layer.x.isFinite { layer.x = 0.5 }
                    if !layer.y.isFinite { layer.y = 0.5 }
                    if !layer.rotation.isFinite { layer.rotation = 0 }
                    if !layer.scale.isFinite { layer.scale = 1 }
                    if !layer.opacity.isFinite { layer.opacity = 1 }
                    if !layer.width.isFinite { layer.width = 0.45 }
                    if layer.fontSize?.isFinite == false { layer.fontSize = nil }
                    studio.layers[i] = layer
                }
                design.studio = studio
            }
            copy.design = design
        }
        copy.albumCrops = albumCrops?.map { value in
            var crop = value
            if !crop.x.isFinite { crop.x = 0 }
            if !crop.y.isFinite { crop.y = 0 }
            if crop.zoom?.isFinite == false { crop.zoom = nil }
            return crop
        }
        return copy
    }
}

enum EPJSON {
    static func encodeDocument<T: Encodable>(_ value: T) throws -> Data {
        do {
            return try encoder().encode(value)
        } catch EncodingError.invalidValue(_, let context) {
            let path = context.codingPath.map(\.stringValue).joined(separator: ".")
            let field = path.isEmpty ? String(localized: "資料格式", bundle: EPInterfaceLanguage.bundle) : path
            throw EPFailure.message(String(localized: "無法寫入明信片，請檢查欄位「\(field)」。", bundle: EPInterfaceLanguage.bundle))
        }
    }

    static func encoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .millisecondsSince1970
        encoder.outputFormatting = [.sortedKeys]
        return encoder
    }
    static func decoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .millisecondsSince1970
        return decoder
    }
}

enum EPFailure: LocalizedError {
    case message(String)
    var errorDescription: String? {
        switch self { case .message(let text): text }
    }
}


// Original Openclipart artwork (CC0). Openings are percentages of the source canvas.
struct EPWebArtwork {
    let id: Int
    let family: String
    let aspect: CGFloat
    let opening: CGRect
    let oval: Bool

    init(_ id: Int, _ family: String, _ aspect: CGFloat, _ x: CGFloat, _ y: CGFloat,
         _ width: CGFloat, _ height: CGFloat, oval: Bool = false) {
        self.id = id
        self.family = family
        self.aspect = aspect
        self.opening = CGRect(x: x / 100, y: y / 100, width: width / 100, height: height / 100)
        self.oval = oval
    }
}

extension EPTemplate {
    var webArtwork: EPWebArtwork? {
        switch self {
        case .web226924: EPWebArtwork(226924, "旅行", 1.07527, 39, 11, 48, 74)
        case .web310861: EPWebArtwork(310861, "花草", 1, 20, 20, 60, 60)
        case .web168919: EPWebArtwork(168919, "底片", 1.48976, 18, 10, 64, 80)
        case .web193036: EPWebArtwork(193036, "花草", 0.6625, 19, 26, 77, 63)
        case .web280234: EPWebArtwork(280234, "插畫", 0.7825, 14, 60, 53, 29)
        case .web308723: EPWebArtwork(308723, "旅行", 1, 19, 18, 62, 64)
        case .web325241: EPWebArtwork(325241, "插畫", 0.9075, 19, 25, 66, 64, oval: true)
        case .web307668: EPWebArtwork(307668, "插畫", 0.8525, 48, 6, 45, 53)
        case .web314946: EPWebArtwork(314946, "古典", 0.78625, 17, 14, 66, 72, oval: true)
        case .web123025: EPWebArtwork(123025, "花草", 1.42857, 22, 22, 56, 56, oval: true)
        case .web205823: EPWebArtwork(205823, "旅行", 0.92625, 16, 12, 56, 59)
        case .web254289: EPWebArtwork(254289, "底片", 1.08548, 2, 17, 96, 65)
        case .web183144: EPWebArtwork(183144, "古典", 0.74557, 15, 11, 54, 62)
        case .web269920: EPWebArtwork(269920, "花草", 1.0266, 15, 14, 83, 83)
        case .web275089: EPWebArtwork(275089, "插畫", 0.8375, 12, 17, 76, 67, oval: true)
        case .web267431: EPWebArtwork(267431, "旅行", 1.68776, 6, 10, 43, 80)
        case .web310749: EPWebArtwork(310749, "旅行", 0.96173, 17, 17, 66, 66, oval: true)
        case .web224557: EPWebArtwork(224557, "花草", 1, 16, 16, 68, 68)
        case .web289222: EPWebArtwork(289222, "底片", 1, 9, 10, 82, 80)
        case .web161875: EPWebArtwork(161875, "古典", 0.9725, 26, 25, 49, 49, oval: true)
        case .web310859: EPWebArtwork(310859, "花草", 0.98191, 21, 21, 58, 58, oval: true)
        case .web183554: EPWebArtwork(183554, "底片", 0.4575, 13, 18, 74, 44)
        case .web191189: EPWebArtwork(191189, "花草", 0.86125, 17, 13, 77, 74)
        case .web175704: EPWebArtwork(175704, "復古", 0.85, 10, 8, 80, 84)
        case .web321320: EPWebArtwork(321320, "花草", 0.57375, 4, 9, 92, 48)
        case .web282878: EPWebArtwork(282878, "插畫", 1, 29, 29, 42, 42, oval: true)
        case .web347972: EPWebArtwork(347972, "古典", 0.76375, 19, 15, 53, 48)
        case .web226917: EPWebArtwork(226917, "旅行", 0.81875, 15, 13, 70, 72)
        case .web276936: EPWebArtwork(276936, "復古", 1.33333, 16, 24, 68, 62)
        case .web194343: EPWebArtwork(194343, "古典", 0.8175, 28, 24, 44, 52, oval: true)
        case .web291004: EPWebArtwork(291004, "花草", 1.16279, 20, 19, 60, 64)
        case .web338418: EPWebArtwork(338418, "復古", 0.92875, 21, 12, 52, 60)
        case .web308721: EPWebArtwork(308721, "旅行", 0.82732, 25, 19, 50, 62, oval: true)
        case .web296293: EPWebArtwork(296293, "古典", 1.18485, 14, 16, 72, 68)
        case .web188800: EPWebArtwork(188800, "復古", 0.745, 13, 9, 74, 78)
        case .web297200: EPWebArtwork(297200, "花草", 1, 20, 20, 60, 60, oval: true)
        case .web320448: EPWebArtwork(320448, "古典", 0.725, 28, 13, 44, 34)
        case .web227730: EPWebArtwork(227730, "花草", 0.77516, 16, 13, 68, 74)
        case .web290851: EPWebArtwork(290851, "花草", 0.83375, 13, 12, 74, 76)
        case .web140395: EPWebArtwork(140395, "旅行", 1.86916, 14, 12, 72, 76)
        case .web169110: EPWebArtwork(169110, "插畫", 1.45985, 4, 6, 92, 66)
        case .web338589: EPWebArtwork(338589, "古典", 0.66875, 24, 15, 52, 68)
        case .web304389: EPWebArtwork(304389, "插畫", 1, 28, 28, 44, 44, oval: true)
        case .web270309: EPWebArtwork(270309, "古典", 1.28094, 15, 18, 70, 64)
        case .web232029: EPWebArtwork(232029, "花草", 0.65875, 18, 29, 64, 55)
        case .web49345: EPWebArtwork(49345, "復古", 1, 17, 17, 66, 66)
        case .web310487: EPWebArtwork(310487, "旅行", 1.00255, 20, 20, 60, 60, oval: true)
        case .web332593: EPWebArtwork(332593, "古典", 0.69625, 9, 21, 82, 75)
        case .web268327: EPWebArtwork(268327, "底片", 1.43885, 7, 10, 86, 80)
        case .web64213: EPWebArtwork(64213, "旅行", 0.73375, 11, 10, 78, 80)
        default: nil
        }
    }
}

struct EPMuseumCover {
    enum Layout: String, CaseIterable {
        case wave = "日系"
        case minimal = "極簡"
        case garden = "花園"
        case cinema = "電影"
        case scrapbook = "拼貼"
        case pop = "幾何"
        case voyage = "旅行"
        case field = "自然"
        case gallery = "油畫"
        case press = "復古"
    }

    let id: Int
    let layout: Layout
    let variant: Int
    var asset: String { "MetArt\(id)" }
}

extension EPTemplate {
    var museumCover: EPMuseumCover? {
        switch self {
        case .met45434: EPMuseumCover(id: 45434, layout: .wave, variant: 0)
        case .met918311: EPMuseumCover(id: 918311, layout: .minimal, variant: 0)
        case .met375808: EPMuseumCover(id: 375808, layout: .garden, variant: 0)
        case .met339760: EPMuseumCover(id: 339760, layout: .cinema, variant: 0)
        case .met655951: EPMuseumCover(id: 655951, layout: .scrapbook, variant: 0)
        case .met333990: EPMuseumCover(id: 333990, layout: .pop, variant: 0)
        case .met55285: EPMuseumCover(id: 55285, layout: .voyage, variant: 0)
        case .met918306: EPMuseumCover(id: 918306, layout: .field, variant: 0)
        case .met436535: EPMuseumCover(id: 436535, layout: .gallery, variant: 0)
        case .met11145: EPMuseumCover(id: 11145, layout: .press, variant: 0)
        case .met53192: EPMuseumCover(id: 53192, layout: .wave, variant: 1)
        case .met459241: EPMuseumCover(id: 459241, layout: .minimal, variant: 1)
        case .met384022: EPMuseumCover(id: 384022, layout: .garden, variant: 1)
        case .met437654: EPMuseumCover(id: 437654, layout: .cinema, variant: 1)
        case .met334125: EPMuseumCover(id: 334125, layout: .scrapbook, variant: 1)
        case .met336327: EPMuseumCover(id: 336327, layout: .pop, variant: 1)
        case .met37053: EPMuseumCover(id: 37053, layout: .voyage, variant: 1)
        case .met918293: EPMuseumCover(id: 918293, layout: .field, variant: 1)
        case .met436528: EPMuseumCover(id: 436528, layout: .gallery, variant: 1)
        case .met459193: EPMuseumCover(id: 459193, layout: .press, variant: 1)
        case .met55609: EPMuseumCover(id: 55609, layout: .wave, variant: 2)
        case .met36722: EPMuseumCover(id: 36722, layout: .minimal, variant: 2)
        case .met383485: EPMuseumCover(id: 383485, layout: .garden, variant: 2)
        case .met11122: EPMuseumCover(id: 11122, layout: .cinema, variant: 2)
        case .met715672: EPMuseumCover(id: 715672, layout: .scrapbook, variant: 2)
        case .met459123: EPMuseumCover(id: 459123, layout: .pop, variant: 2)
        case .met45283: EPMuseumCover(id: 45283, layout: .voyage, variant: 2)
        case .met918304: EPMuseumCover(id: 918304, layout: .field, variant: 2)
        case .met437998: EPMuseumCover(id: 437998, layout: .gallery, variant: 2)
        case .met438015: EPMuseumCover(id: 438015, layout: .press, variant: 2)
        case .met37196: EPMuseumCover(id: 37196, layout: .wave, variant: 3)
        case .met918307: EPMuseumCover(id: 918307, layout: .minimal, variant: 3)
        case .met365338: EPMuseumCover(id: 365338, layout: .garden, variant: 3)
        case .met11125: EPMuseumCover(id: 11125, layout: .cinema, variant: 3)
        case .met715686: EPMuseumCover(id: 715686, layout: .scrapbook, variant: 3)
        case .met436532: EPMuseumCover(id: 436532, layout: .pop, variant: 3)
        case .met49931: EPMuseumCover(id: 49931, layout: .voyage, variant: 3)
        case .met461548: EPMuseumCover(id: 461548, layout: .field, variant: 3)
        case .met436819: EPMuseumCover(id: 436819, layout: .gallery, variant: 3)
        case .met437657: EPMuseumCover(id: 437657, layout: .press, variant: 3)
        case .met55281: EPMuseumCover(id: 55281, layout: .wave, variant: 4)
        case .met55587: EPMuseumCover(id: 55587, layout: .minimal, variant: 4)
        case .met337071: EPMuseumCover(id: 337071, layout: .garden, variant: 4)
        case .met333817: EPMuseumCover(id: 333817, layout: .cinema, variant: 4)
        case .met366085: EPMuseumCover(id: 366085, layout: .scrapbook, variant: 4)
        case .met437835: EPMuseumCover(id: 437835, layout: .pop, variant: 4)
        case .met53659: EPMuseumCover(id: 53659, layout: .voyage, variant: 4)
        case .met461566: EPMuseumCover(id: 461566, layout: .field, variant: 4)
        case .met437658: EPMuseumCover(id: 437658, layout: .gallery, variant: 4)
        case .met12116: EPMuseumCover(id: 12116, layout: .press, variant: 4)
        default: nil
        }
    }
}

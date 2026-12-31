import SwiftUI

enum EPArtLibrary {
    static func image(for template: EPTemplate) -> String {
        if let cover = template.museumCover {
            // Pair each layout with a different sample, independent of the user's photo.
            return switch cover.id {
            case 45434: "MetArt436535"
            case 918311: "MetArt11125"
            case 375808: "MetArt436528"
            case 339760: "MetArt55609"
            case 655951: "MetArt437658"
            case 333990: "MetArt11122"
            case 55285: "MetArt459193"
            case 918306: "MetArt55281"
            case 436535: "MetArt55285"
            case 11145: "MetArt37053"
            case 53192: "MetArt438015"
            case 459241: "MetArt49931"
            case 384022: "MetArt11145"
            case 437654: "MetArt437835"
            case 334125: "MetArt437998"
            case 336327: "MetArt53192"
            case 37053: "MetArt437657"
            case 918293: "MetArt383485"
            case 436528: "MetArt715686"
            case 459193: "MetArt45434"
            case 55609: "MetArt436819"
            case 36722: "MetArt45283"
            case 383485: "MetArt12116"
            case 11122: "MetArt55587"
            case 715672: "MetArt365338"
            case 459123: "MetArt37196"
            case 45283: "MetArt339760"
            case 918304: "MetArt384022"
            case 437998: "MetArt437654"
            case 438015: "MetArt918306"
            case 37196: "MetArt715672"
            case 918307: "MetArt436532"
            case 365338: "MetArt336327"
            case 11125: "MetArt53659"
            case 715686: "MetArt918293"
            case 436532: "MetArt375808"
            case 49931: "MetArt334125"
            case 461548: "MetArt655951"
            case 436819: "MetArt459123"
            case 437657: "MetArt333990"
            case 55281: "MetArt366085"
            case 55587: "MetArt918304"
            case 337071: "MetArt459241"
            case 333817: "MetArt461566"
            case 366085: "MetArt918311"
            case 437835: "MetArt36722"
            case 53659: "MetArt333817"
            case 461566: "MetArt337071"
            case 437658: "MetArt918307"
            case 12116: "MetArt461548"
            default: "PostcardCoast"
            }
        }
        return switch template {
        case .web310861, .web280234, .web307668, .web205823, .web269920, .web310749, .web161875, .web191189, .web282878, .web276936, .web338418, .web188800, .web227730, .web169110, .web270309, .web310487, .web64213: "PostcardGarden"
        case .web168919, .web308723, .web314946, .web254289, .web275089, .web224557, .web310859, .web175704, .web347972, .web194343, .web308721, .web297200, .web290851, .web338589, .web232029, .web332593: "PostcardRoom"
        case .campPatch, .honeyJar, .snowPost: "PostcardGarden"
        case .tvNight, .libraryLoan, .noren, .popPrint: "PostcardRoom"
        case .botanyLab, .bambooFold, .moonLetter, .indigoDye, .polarDay, .museumTag: "PostcardGarden"
        case .metroMap, .marketDay, .movieStub, .instantDate, .recordSleeve, .memphis, .linenBook: "PostcardRoom"
        case .voyage, .film, .airmail, .ticket, .gallery: "PostcardCoast"
        case .everyday, .polaroid, .journal, .cassette, .nightStack, .oldStreet, .tripPrints, .coffeeLetter, .cityPress, .filmLab: "PostcardRoom"
        case .nature, .botanical, .midnight, .pinkAlbum, .flowerPaper, .parisLights, .matchaNote, .sakuraWindow, .violetGallery: "PostcardGarden"
        default: [.pressed, .nouveau, .seasons, .dream, .soundprint].contains(template) ? "PostcardGarden" : "PostcardCoast"
        }
    }
}

struct EPPaperBackground: View {
    var body: some View {
        EPStyle.paper
            .overlay {
                Canvas { context, size in
                    // Stable, subtle paper fibres; no random redraws or external texture request.
                    for index in 0..<700 {
                        let x = CGFloat((index * 127 + 43) % 997) / 997 * size.width
                        let y = CGFloat((index * 239 + 17) % 991) / 991 * size.height
                        context.fill(Path(CGRect(x: x, y: y, width: index.isMultiple(of: 3) ? 2 : 1, height: 1)),
                                     with: .color(EPStyle.ink.opacity(0.035)))
                    }
                }
                .accessibilityHidden(true)
                .allowsHitTesting(false)
            }
            .ignoresSafeArea()
    }
}

struct EPPostmark: View {
    var body: some View {
        VStack(spacing: 3) {
            Text("ECHOPOST").font(.system(size: 8, weight: .semibold, design: .monospaced)).tracking(1)
            Rectangle().frame(height: 0.7).padding(.horizontal, 9)
            Text(Date.now, format: .dateTime.month(.twoDigits).day(.twoDigits))
                .font(.system(size: 11, weight: .medium, design: .monospaced))
            Text("SOUND MAIL").font(.system(size: 6, design: .monospaced)).tracking(1)
        }
        .frame(width: 62, height: 62)
        .overlay(Circle().strokeBorder(lineWidth: 1))
        .overlay(Circle().inset(by: 4).strokeBorder(lineWidth: 0.6))
        .rotationEffect(.degrees(-12))
        .accessibilityHidden(true)
    }
}

struct EPAirmailEdge: View {
    var body: some View {
        GeometryReader { geometry in
            Path { path in
                for index in 0..<Int(geometry.size.width / 20) + 2 {
                    let x = CGFloat(index) * 20
                    path.move(to: CGPoint(x: x, y: 0))
                    path.addLine(to: CGPoint(x: x + 10, y: 0))
                    path.addLine(to: CGPoint(x: x + 3, y: 5))
                    path.addLine(to: CGPoint(x: x - 7, y: 5))
                    path.closeSubpath()
                }
            }.fill(EPStyle.green.opacity(0.5))
        }
        .frame(height: 5).clipped().accessibilityHidden(true)
    }
}

struct EPHomeHero: View {
    let card: EPCard?
    let imageURL: URL?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            if let card {
                EPPostcardFront(card: card, imageURL: imageURL, compact: true)
                    .rotationEffect(.degrees(-1.5)).padding(.vertical, 7)
            } else {
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(EPStyle.tan.opacity(0.25))
                    .rotationEffect(.degrees(3))
                    .padding(.horizontal, 6)
                VStack(alignment: .leading, spacing: 0) {
                    ZStack(alignment: .topTrailing) {
                        EPPhoto(url: imageURL, template: card?.template ?? .voyage)
                            .frame(height: 200).clipped()
                        EPStamp().padding(14)
                    }
                    HStack(alignment: .center, spacing: 14) {
                        VStack(alignment: .leading, spacing: 7) {
                            Text(card?.displayTitle ?? String(localized: "下一封回憶，從今天開始。", bundle: EPInterfaceLanguage.bundle))
                                .font(.system(.headline, design: .serif))
                                .foregroundStyle(EPStyle.ink).lineLimit(2)
                            HStack(spacing: 5) {
                                Image(systemName: "waveform")
                                Text(card == nil ? String(localized: "留住一個值得再聽的瞬間", bundle: EPInterfaceLanguage.bundle) : card?.isDemo == true ? String(localized: "聲音示範 · 合成音訊", bundle: EPInterfaceLanguage.bundle) : String(localized: "你的聲音明信片", bundle: EPInterfaceLanguage.bundle))
                            }
                            .font(.caption2).foregroundStyle(EPStyle.muted)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: card == nil ? "arrow.up.right" : "arrow.right")
                            .font(.body.weight(.medium))
                            .foregroundStyle(EPStyle.green)
                            .frame(width: 42, height: 42)
                            .background(EPStyle.green.opacity(0.07), in: Circle())
                    }.padding(17)
                    EPAirmailEdge()
                }
                .padding(7)
                .background(.white, in: RoundedRectangle(cornerRadius: 7))
                .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(EPStyle.line.opacity(0.6)))
                .rotationEffect(.degrees(-1.5))
                .shadow(color: EPStyle.ink.opacity(0.12), radius: 18, x: 0, y: 10)
            }
            .padding(.vertical, 7)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(card.map { String(localized: "打開明信片，", bundle: EPInterfaceLanguage.bundle) + $0.displayTitle } ?? String(localized: "開始製作第一封明信片", bundle: EPInterfaceLanguage.bundle))
    }
}

struct EPHomeActions: View {
    let create: () -> Void
    let claim: () -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 12))
            : AnyLayout(HStackLayout(spacing: 12))
        layout {
            Button(action: create) { Label(String(localized: "製作明信片", bundle: EPInterfaceLanguage.bundle), systemImage: "mic.fill") }
                .buttonStyle(EPPrimaryButton())
                .accessibilityIdentifier("createPostcard")
            Button(action: claim) { Label(String(localized: "領取來信", bundle: EPInterfaceLanguage.bundle), systemImage: "envelope.open") }
                .buttonStyle(EPPrimaryButton(filled: false))
                .accessibilityIdentifier("claimPostcard")
        }
    }
}

struct EPDailyPrompt: View {
    let prompt: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(alignment: .center, spacing: 14) {
                Image(systemName: "sun.max")
                    .font(.title2).foregroundStyle(EPStyle.rust)
                    .frame(width: 44, height: 44)
                    .background(EPStyle.rust.opacity(0.07), in: Circle())
                VStack(alignment: .leading, spacing: 6) {
                    Text(String(localized: "今日採集靈感", bundle: EPInterfaceLanguage.bundle)).font(.caption).foregroundStyle(EPStyle.muted)
                    Text(prompt).font(.subheadline.weight(.medium)).foregroundStyle(EPStyle.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                Image(systemName: "arrow.up.right").font(.caption).foregroundStyle(EPStyle.muted)
            }
            .padding(16)
            .background(EPStyle.card, in: RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(EPStyle.line.opacity(0.5)))
        }
        .buttonStyle(.plain)
        .accessibilityHint(String(localized: "開始錄製今天的聲音", bundle: EPInterfaceLanguage.bundle))
    }
}

struct EPMailboxHeader: View {
    var body: some View {
        HStack(alignment: .center, spacing: 18) {
            VStack(alignment: .leading, spacing: 9) {
                Text("LETTERS IN SOUND").font(.system(.caption2, design: .monospaced)).tracking(2)
                    .foregroundStyle(EPStyle.muted)
                Text(String(localized: "讓想念，\n有個收件地址。", bundle: EPInterfaceLanguage.bundle))
                    .font(.system(.title2, design: .serif, weight: .medium))
                    .lineSpacing(5).foregroundStyle(EPStyle.green)
                Text(String(localized: "寄出的是聲音，抵達的是心意。", bundle: EPInterfaceLanguage.bundle))
                    .font(.caption).foregroundStyle(EPStyle.muted)
            }
            Spacer(minLength: 0)
            EPPostmark().foregroundStyle(EPStyle.rust.opacity(0.8))
        }
        .padding(22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(EPStyle.card, in: RoundedRectangle(cornerRadius: 20))
        .overlay(alignment: .bottom) { EPAirmailEdge().padding(.horizontal, 15) }
    }
}

struct EPAssetCreditsView: View {
    var body: some View {
        List {
            Section {
                Text(String(localized: "明信片背景選自公有領域繪畫，保留畫作名稱、作者與來源。圖片隨 App 儲存，無需連線載入。", bundle: EPInterfaceLanguage.bundle))
                    .font(.callout)
            }
            Section(String(localized: "內建藝術背景", bundle: EPInterfaceLanguage.bundle)) {
                if let url = URL(string: "https://commons.wikimedia.org/wiki/File:Claude_Monet_-_Cliff_Walk_at_Pourville_-_Google_Art_Project.jpg") {
                    Link("Claude Monet · Cliff Walk at Pourville（1882）", destination: url)
                }
                if let url = URL(string: "https://commons.wikimedia.org/wiki/File:Claude_Monet_-_Water_Lilies_-_1906,_Ryerson.jpg") {
                    Link("Claude Monet · Water Lilies（1906）", destination: url)
                }
                if let url = URL(string: "https://commons.wikimedia.org/wiki/File:Vincent_van_Gogh_-_The_Bedroom_-_Google_Art_Project.jpg") {
                    Link("Vincent van Gogh · The Bedroom（1889）", destination: url)
                }
                Text(String(localized: "來源：Wikimedia Commons。三件作品均為芝加哥藝術博物館館藏，檔案頁標示 Public Domain／PD-Art。App 會依容器裁切顯示。", bundle: EPInterfaceLanguage.bundle))
                    .font(.caption).foregroundStyle(EPStyle.muted)
            }
            Section(String(localized: "介面與聲音", bundle: EPInterfaceLanguage.bundle)) {
                Text(String(localized: "郵票邊框、郵戳、信封與紙張質感由 SwiftUI 繪製。介面圖示使用 Apple SF Symbols；示範音訊為程式合成，不代表畫作地點的實際錄音。", bundle: EPInterfaceLanguage.bundle))
                    .font(.callout)
            }
        }
        .navigationTitle(String(localized: "素材來源", bundle: EPInterfaceLanguage.bundle))
        .tint(EPStyle.green)
    }
}

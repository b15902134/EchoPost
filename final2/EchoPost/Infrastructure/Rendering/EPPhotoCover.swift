import SwiftUI

struct EPPhotoCover: View {
    let card: EPCard
    let imageURL: URL?
    let compact: Bool
    private var design: EPCardDesign { card.cardDesign }
    private var space: CGFloat { compact ? 12 : 20 }
    private var height: CGFloat { compact ? 180 : 270 }
    private var ink: Color { design.palette.accent }
    private var customPalette: Bool { design.usesCustomPalette == true }
    private func paperColor(_ original: Color) -> Color {
        customPalette ? design.palette.paper : original
    }
    private func textColor(_ original: Color) -> Color {
        customPalette ? ink : original
    }

    var body: some View {
        VStack(spacing: 0) {
            switch card.template {
            case .london:
                VStack(alignment: .leading, spacing: space * 0.65) {
                    HStack(spacing: 10) {
                        Text(verbatim: "ECHO POST")
                            .font(.system(size: compact ? 9 : 11, weight: .bold, design: .serif))
                            .tracking(2)
                            .fixedSize()
                        rule
                        Image(systemName: "paperplane.fill")
                            .font(.caption)
                            .foregroundStyle(textColor(Color(epHex: "BD5035")))
                    }
                    title
                    photo
                    metadata
                }.padding(space)
            case .nightStack:
                VStack(alignment: .leading, spacing: space * 0.7) {
                    photo.padding(6).padding(.bottom, space)
                        .background(Color(epHex: "FFF8EA"))
                        .background(Color(epHex: "A48A72").rotationEffect(.degrees(-3)))
                        .shadow(color: .black.opacity(0.32), radius: 6, y: 5)
                        .padding(space * 0.55)
                    title
                    metadata.foregroundStyle(textColor(Color(epHex: "E4C7A5")))
                }
                .padding(space)
                .foregroundStyle(textColor(Color(epHex: "FFF8EA")))
                .background(paperColor(Color(epHex: "292428")))
            case .verona:
                VStack(alignment: .leading, spacing: space * 0.6) {
                    photo.clipShape(UnevenRoundedRectangle(topLeadingRadius: space * 4))
                    HStack(spacing: 10) {
                        Text(verbatim: "Saluti da")
                            .font(.system(.subheadline, design: .serif)).italic()
                            .fixedSize()
                        rule
                        Circle().fill(Color(epHex: "CC5132")).frame(width: space, height: space)
                    }
                    title
                    metadata
                }
                .padding(space)
                .background(paperColor(Color(epHex: "FFF0CF")))
                .foregroundStyle(textColor(Color(epHex: "75402E")))
            case .seaCliffs:
                photo
                VStack(alignment: .leading, spacing: space * 0.55) {
                    HStack(spacing: 10) {
                        Image(systemName: "water.waves")
                        rule
                    }
                    .font(.caption)
                    .foregroundStyle(textColor(Color(epHex: "A5D9D0")))
                    title
                    metadata
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(space)
                .background(paperColor(Color(epHex: "153B45")))
                .foregroundStyle(textColor(.white))
            case .oldStreet:
                VStack(spacing: 10) {
                    photo
                    HStack { rule; Text("◆").font(.caption); rule }
                    title
                    metadata
                }.padding(space).overlay(Rectangle().strokeBorder(ink.opacity(0.55)).padding(5))
            case .fourViews:
                VStack(spacing: 5) {
                    photo
                    VStack(spacing: 7) {
                        title
                        metadata
                    }.frame(maxWidth: .infinity).padding(space)
                        .background(paperColor(Color(epHex: "AB5035"))).foregroundStyle(textColor(.white))
                }.padding(8)
            case .flowerPaper:
                VStack(spacing: 0) {
                    floralBand
                    photo
                    VStack(spacing: 8) { title; metadata }
                        .frame(maxWidth: .infinity).padding(space).background(paperColor(Color(epHex: "FFFCF4")))
                    floralBand
                }
            case .parisLights:
                photo
                VStack(spacing: 10) {
                    HStack { rule; Text("✦  ✧  ✦"); rule }.foregroundStyle(textColor(Color(epHex: "D6AC67")))
                    title.foregroundStyle(textColor(Color(epHex: "FFE4AC")))
                    metadata.foregroundStyle(textColor(.white))
                }.padding(space).frame(maxWidth: .infinity).background(paperColor(Color(epHex: "132C43")))
            case .tripPrints:
                VStack(alignment: .leading, spacing: space) {
                    photo.padding(8).padding(.bottom, 14).background(.white)
                        .shadow(color: .black.opacity(0.16), radius: 4, y: 3)
                        .rotationEffect(.degrees(-2)).padding(8)
                    title
                    metadata
                }.padding(space)
            case .pinkAlbum:
                VStack(spacing: 12) {
                    title
                    metadata
                    photo.clipShape(UnevenRoundedRectangle(topLeadingRadius: 110, topTrailingRadius: 110))
                }.padding(space).background(paperColor(Color(epHex: "FAE5E8"))).foregroundStyle(textColor(Color(epHex: "733946")))
            default:
                if let art = card.template.museumCover {
                    museumCover(art)
                } else if let art = card.template.webArtwork {
                    webCover(art)
                } else {
                    additionalCover
                }
            }
        }
        .foregroundStyle(ink)
    }


    private func museumCover(_ art: EPMuseumCover) -> some View {
        let h = height
        let flipped = art.variant.isMultiple(of: 2)
        let accent = customPalette ? ink : Color(epHex: ["D84B32", "22529B", "6D8147", "A84669", "CE8627"][art.variant])
        let paper = customPalette ? design.palette.paper : Color(epHex: ["FFF6E4", "EEF4FA", "F0F3DF", "FFF0F4", "FFF4D6"][art.variant])
        let printImage = Color.clear.overlay {
            Image(art.asset).resizable().scaledToFill()
        }.clipped().accessibilityHidden(true)
        let caption = VStack(spacing: 6) { title; metadata }

        return VStack(spacing: 0) {
            switch art.layout {
            case .wave:
                printImage.frame(height: h * 0.36)
                HStack {
                    title
                    Spacer()
                    Text("旅").font(.title3.bold()).padding(5).foregroundStyle(.white)
                        .background(Color(epHex: "B83D2F"), in: RoundedRectangle(cornerRadius: 3))
                }.padding(space)
                picture.frame(height: h * 0.85)
                metadata.padding(12)
            case .minimal:
                picture.frame(height: h * 1.06)
                HStack {
                    VStack(alignment: .leading, spacing: 7) { title; metadata }
                    Spacer()
                    Image(art.asset).resizable().scaledToFit().frame(width: h * 0.27, height: h * 0.29)
                }.padding(.top, space)
            case .garden:
                VStack(spacing: 0) {
                    picture.frame(height: h)
                    caption.padding(space)
                }
                .padding(8).background(paper)
                .padding(space * 1.45).background(printImage)
            case .cinema:
                printImage.frame(height: h * 0.29)
                caption.padding(space).foregroundStyle(textColor(.white))
                picture.frame(height: h * 0.82)
                HStack {
                    Text("ECHO POST")
                    Spacer()
                    Text("VOL. 0\(art.variant + 1)")
                }.font(.caption2.monospaced()).tracking(2).foregroundStyle(textColor(.white)).padding(space)
            case .scrapbook:
                ZStack {
                    printImage
                    picture.frame(height: h * 0.88)
                        .padding(7).background(.white)
                        .shadow(color: .black.opacity(0.22), radius: 5, y: 4)
                        .rotationEffect(.degrees(flipped ? -4 : 4))
                        .padding(.horizontal, space * 1.8)
                }.frame(height: h * 1.32)
                caption.padding(space)
            case .pop:
                HStack(spacing: 0) {
                    if flipped { printImage.frame(width: h * 0.34) }
                    picture
                    if !flipped { printImage.frame(width: h * 0.34) }
                }.frame(height: h * 1.1)
                HStack {
                    title
                    Spacer()
                    Text("0\(art.variant + 1)").font(.system(size: compact ? 36 : 56, weight: .black))
                }.padding(space).foregroundStyle(customPalette ? design.palette.paper : .white).background(accent)
                metadata.padding(10)
            case .voyage:
                HStack {
                    Text("AIR MAIL").font(.caption.bold()).tracking(2)
                    Spacer()
                    metadata
                }.foregroundStyle(accent).padding(space)
                picture.frame(height: h * 0.93)
                HStack(spacing: 14) {
                    printImage.frame(width: h * 0.42, height: h * 0.29)
                        .padding(4).background(.white).rotationEffect(.degrees(-5))
                    title
                    Spacer()
                }.padding(space)
            case .field:
                HStack(spacing: 12) {
                    if flipped { printImage.frame(width: h * 0.36) }
                    VStack(alignment: .leading, spacing: 12) {
                        Text("FIELD NOTES").font(.caption2.monospaced()).tracking(2)
                        title
                    }.frame(maxWidth: .infinity, alignment: .leading)
                    if !flipped { printImage.frame(width: h * 0.36) }
                }.frame(minHeight: h * 0.43).padding(.bottom, 12)
                picture.frame(height: h * 0.94)
                metadata.padding(.top, 12)
            case .gallery:
                title.padding(space)
                picture.frame(height: h * 0.95)
                printImage.frame(height: h * 0.28).padding(.top, 5)
                metadata.padding(space)
            case .press:
                Divider()
                Text("THE DAILY POST").font(.system(.headline, design: .serif).bold()).tracking(2).padding(7)
                Divider()
                HStack(alignment: .center) {
                    title.frame(maxWidth: .infinity, alignment: .leading)
                    printImage.frame(width: h * 0.42, height: h * 0.3)
                }.padding(.vertical, 10)
                picture.frame(height: h * 0.88)
                metadata.padding(.top, 12)
            }
        }
        .padding([.minimal, .press, .field, .gallery].contains(art.layout) ? space : 0)
        .background(art.layout == .cinema ? paperColor(Color(epHex: "141414")) : paper)
    }

    private func webCover(_ art: EPWebArtwork) -> some View {
        VStack(spacing: 10) {
            Image("WebCover\(art.id)")
                .resizable()
                .aspectRatio(art.aspect, contentMode: .fit)
                .overlay {
                    GeometryReader { proxy in
                        let rect = art.opening
                        picture
                            .frame(width: proxy.size.width * rect.width, height: proxy.size.height * rect.height)
                            .mask {
                                if art.oval { Ellipse() } else { Rectangle() }
                            }
                            .position(x: proxy.size.width * rect.midX, y: proxy.size.height * rect.midY)
                    }
                }
                .frame(maxHeight: compact ? 230 : 430)
            title
            metadata
        }
        .padding(space)
    }

    private var photo: some View {
        picture.frame(minHeight: height, maxHeight: compact ? height : .infinity)
    }

    private var picture: some View {
        EPPostcardPhoto(card: card, imageURL: imageURL)
            .saturation(design.filter.saturation)
            .contrast(design.filter.contrast)
            .brightness(design.filter.brightness + (design.studioOptions.exposure ?? 0))
            .opacity(design.studioOptions.photoOpacity ?? 1)
            .overlay(design.filter.tint.allowsHitTesting(false))
            .overlay { EPPhotoFrameArt(style: design.photoFrame ?? .plain) }
            .clipped()
    }

    private var title: some View {
        Text(card.displayTitle).font(design.headingFont(compact: compact))
            .modifier(EPObjectTarget(object: .typography))
            .tracking(design.studioOptions.tracking)
            .lineLimit(compact ? 2 : nil)
            .multilineTextAlignment(design.centered ? .center : .leading)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var metadata: some View {
        VStack(alignment: design.centered ? .center : .leading, spacing: 6) {
            if design.showPlace || design.showDate {
                HStack(spacing: 6) { EPCardMetadata(card: card) }
                    .font(.caption2).opacity(0.85)
            }
            track
        }
    }

    @ViewBuilder private var track: some View {
        if !design.caption.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            Text(design.caption)
                .font(design.writingFont(.caption))
                .lineLimit(compact ? 1 : 2)
                .fixedSize(horizontal: false, vertical: true)
        }
        EPFrontDetails(card: card, compact: compact)
        if design.showWaveform && card.hasSound {
            EPFrontTrack(card: card, compact: compact)
                .modifier(EPObjectTarget(object: .waveform))
        }
    }

    private var rule: some View {
        Rectangle().frame(height: 1).opacity(0.55)
    }

    private var floralBand: some View {
        HStack {
            ForEach(0..<7) { index in
                Image(systemName: index.isMultiple(of: 2) ? "leaf.fill" : "camera.macro")
                    .rotationEffect(.degrees(index.isMultiple(of: 2) ? -25 : 20))
                    .frame(maxWidth: .infinity)
            }
        }.padding(10).foregroundStyle(ink.opacity(0.65)).accessibilityHidden(true)
    }
}

private extension EPPhotoCover {
    @ViewBuilder
    var additionalCover: some View {
        switch card.template {
        case .islandMail:
            VStack(alignment: .leading, spacing: 10) {
                airmailStripe
                HStack {
                    Text("AIR MAIL").tracking(3)
                    Spacer()
                    Text("南島通信").tracking(2)
                }.font(.caption.monospaced().bold()).foregroundStyle(textColor(Color(epHex: "A63F32")))
                photo
                title
                metadata
                airmailStripe
            }.padding(space)
        case .alpinePass:
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("ALPINE EXPRESS").tracking(2)
                    Spacer()
                    Text("1 WAY")
                }.font(.caption.monospaced().bold()).padding(12)
                    .foregroundStyle(.white).background(Color(epHex: "264E40"))
                photo
                perforation.padding(.vertical, 14)
                HStack {
                    VStack(alignment: .leading, spacing: 8) { title; metadata }
                    Spacer()
                    Image(systemName: "barcode").font(.largeTitle)
                }.padding(.horizontal, 10).padding(.bottom, 12)
            }.overlay(Rectangle().strokeBorder(ink.opacity(0.45))).padding(space)
        case .sunsetBay:
            VStack(spacing: 0) {
                photo
                VStack(spacing: 8) {
                    HStack { rule; Text("SUNSET BAY").tracking(3).font(.caption2).fixedSize(); rule }
                    title
                    metadata
                }.padding(space).foregroundStyle(textColor(Color(epHex: "47263D")))
                    .background(LinearGradient(colors: [paperColor(Color(epHex: "FFE5B0")), customPalette ? design.palette.printColor.opacity(0.22) : Color(epHex: "F8A389")], startPoint: .top, endPoint: .bottom))
            }
        case .filmLab:
            VStack(spacing: 12) {
                HStack {
                    Text("135  /  COLOR")
                    Spacer()
                    Text("36 EXP   ▷")
                }.font(.caption.monospaced()).foregroundStyle(textColor(Color(epHex: "F1AE59")))
                HStack(spacing: 9) {
                    filmEdge
                    photo
                    filmEdge
                }
                title
                metadata
            }.padding(space).foregroundStyle(textColor(.white)).background(paperColor(Color(epHex: "202124")))
        case .coffeeLetter:
            VStack(spacing: 12) {
                Text("CAFÉ  •  MEMORIES").font(.headline.monospaced()).tracking(2)
                perforation
                photo
                HStack { Text("01").font(.caption.monospaced()); title; Spacer() }
                perforation
                metadata
                Text("THANK YOU").font(.caption2.monospaced()).tracking(4)
            }.padding(space).background(paperColor(Color(epHex: "FFF8E7")))
                .foregroundStyle(textColor(Color(epHex: "593B29")))
                .shadow(color: .black.opacity(0.12), radius: 4, y: 3).padding(space)
        case .bluePorcelain:
            VStack(spacing: 12) {
                Text("◆  ◇  ◆").tracking(5)
                photo
                title
                metadata
            }.padding(space).foregroundStyle(textColor(Color(epHex: "16477C")))
                .overlay(Rectangle().strokeBorder(Color(epHex: "205797"), lineWidth: 2))
                .overlay(Rectangle().strokeBorder(Color(epHex: "205797")).padding(5))
                .padding(9)
        case .matchaNote:
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    photo
                    VStack(spacing: 10) {
                        Text("四\n季\n小\n箋").font(.system(.headline, design: .serif)).lineSpacing(5)
                        Text("茶").font(.caption).padding(5).foregroundStyle(.white)
                            .background(Color(epHex: "AD4438"))
                    }.frame(width: 30)
                }
                title
                rule
                metadata
            }.padding(space)
        case .sakuraWindow:
            VStack(spacing: 12) {
                HStack { rule; Text("春  の  便  り").font(.caption); rule }
                photo.clipShape(RoundedRectangle(cornerRadius: 24))
                    .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(.white, lineWidth: 4))
                title
                metadata
            }.padding(space).background(paperColor(Color(epHex: "FBE6E8"))).foregroundStyle(textColor(Color(epHex: "76354C")))
        case .cityPress:
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline) {
                    Text("CITY").font(.system(size: compact ? 36 : 50, weight: .black)).tracking(-2)
                    Spacer()
                    Text("VOL. 01").font(.caption.monospaced().bold())
                }.foregroundStyle(textColor(Color(epHex: "B33126")))
                photo
                Rectangle().fill(Color(epHex: "B33126")).frame(height: 4)
                title
                metadata
            }.padding(space)
        case .violetGallery:
            VStack(spacing: space) {
                Text("GALERIE").font(.system(.caption, design: .serif)).tracking(6)
                photo.padding(7).overlay(Rectangle().strokeBorder(Color(epHex: "DEBD80")))
                title
                metadata
            }.padding(space).background(paperColor(Color(epHex: "3B2B48"))).foregroundStyle(textColor(Color(epHex: "FBE8C8")))
        default:
            collectionCover
        }
    }

    var airmailStripe: some View {
        Canvas { context, size in
            for index in 0...Int(size.width / 18) {
                let x = CGFloat(index) * 18
                var stripe = Path()
                stripe.move(to: CGPoint(x: x, y: size.height))
                stripe.addLine(to: CGPoint(x: x + 7, y: 0))
                stripe.addLine(to: CGPoint(x: x + 17, y: 0))
                stripe.addLine(to: CGPoint(x: x + 10, y: size.height))
                stripe.closeSubpath()
                context.fill(stripe, with: .color(Color(epHex: index.isMultiple(of: 2) ? "BB493B" : "365A82")))
            }
        }.frame(height: 7).clipped().accessibilityHidden(true)
    }

    var perforation: some View {
        Color.clear.frame(height: 1).overlay {
            GeometryReader { geometry in
                Path { path in
                    path.move(to: .zero)
                    path.addLine(to: CGPoint(x: geometry.size.width, y: 0))
                }.stroke(style: StrokeStyle(lineWidth: 1, dash: [5, 4]))
            }
        }
    }

    var filmEdge: some View {
        Canvas { context, size in
            for y in stride(from: CGFloat(2), to: size.height - 10, by: 17) {
                context.fill(Path(roundedRect: CGRect(x: 0, y: y, width: 8, height: 10), cornerRadius: 2), with: .color(Color(epHex: "F1EADC")))
            }
        }.frame(width: 8)
    }
}

private extension EPPhotoCover {
    @ViewBuilder
    var collectionCover: some View {
        switch card.template {
        case .boardingGate, .campPatch, .calendarDay, .honeyJar, .tvNight, .libraryLoan, .noren, .snowPost, .popPrint, .galleryArch:
            keepsakeCover
        case .portPass, .desertPost, .metroMap, .polarDay:
            journeyCover
        case .botanyLab, .marketDay, .morningNews, .linenBook:
            dailyCover
        case .movieStub, .instantDate, .blueprint, .recordSleeve:
            retroCover
        case .moonLetter, .indigoDye, .redSun, .bambooFold:
            japanCover
        default:
            galleryCover
        }
    }

    var captionBlock: some View {
        VStack(alignment: design.centered ? .center : .leading, spacing: 6) {
            title
            metadata
        }.frame(maxWidth: .infinity, alignment: design.centered ? .center : .leading)
    }

    func imprint(_ left: String, _ right: String) -> some View {
        HStack {
            Text(left)
            Spacer()
            Text(right)
        }.font(.caption2.monospaced().bold()).tracking(1.2).lineLimit(1).minimumScaleFactor(0.7)
    }

    @ViewBuilder
    var journeyCover: some View {
        switch card.template {
        case .portPass:
            VStack(spacing: 10) {
                imprint("FERRY PASS", "PIER  07")
                HStack(spacing: 0) {
                    photo
                    VStack(spacing: 12) {
                        Image(systemName: "ferry.fill")
                        Text("0\n7").font(.title.bold().monospacedDigit())
                    }.frame(width: compact ? 42 : 56).frame(maxHeight: .infinity)
                        .foregroundStyle(.white).background(Color(epHex: "176974"))
                }
                perforation
                captionBlock
            }.padding(space)
        case .desertPost:
            VStack(spacing: 0) {
                HStack {
                    Text("SAHARA").font(.title2.bold()).tracking(3)
                    Spacer()
                    Circle().fill(Color(epHex: "D55830")).frame(width: 42, height: 42)
                }.padding(space)
                photo
                Color(epHex: "D17948").frame(height: 10)
                Color(epHex: "993D29").frame(height: 6)
                captionBlock.padding(space)
            }
        case .metroMap:
            VStack(spacing: 14) {
                captionBlock
                HStack(spacing: 0) {
                    ForEach(["D64939", "DBA41C", "178773", "325381"], id: \.self) { hex in
                        Rectangle().fill(Color(epHex: hex)).frame(height: 5)
                            .overlay(Circle().fill(.white).frame(width: 12, height: 12)
                                .overlay(Circle().stroke(Color(epHex: hex), lineWidth: 3)))
                    }
                }
                photo
                imprint("CITY TRANSIT", "LINE 04")
            }.padding(space)
        default:
            HStack(spacing: 0) {
                VStack(spacing: 8) {
                    ForEach(0..<12) { mark in
                        Rectangle().frame(width: mark.isMultiple(of: 3) ? 17 : 8, height: 1)
                    }
                    Text("N").font(.caption.bold())
                }.frame(width: 34).frame(maxHeight: .infinity).background(Color(epHex: "B8D8E4"))
                VStack(spacing: 12) {
                    imprint("ARCTIC", "66° 34′ N")
                    photo
                    captionBlock
                }.padding(space)
            }
        }
    }

    @ViewBuilder
    var dailyCover: some View {
        switch card.template {
        case .botanyLab:
            VStack(spacing: 10) {
                imprint("HERBARIUM", "No. 021")
                photo.padding(5).overlay(Rectangle().strokeBorder(ink, lineWidth: 1))
                HStack {
                    captionBlock
                    Image(systemName: "leaf").font(.title)
                }
                rule
            }.padding(space)
        case .marketDay:
            VStack(spacing: 12) {
                checkerBand
                captionBlock.padding(.horizontal, space)
                photo.padding(.horizontal, space)
                checkerBand
            }
        case .morningNews:
            VStack(spacing: 8) {
                rule
                Text("The Morning Post").font(.system(compact ? .title2 : .largeTitle, design: .serif).bold())
                    .lineLimit(1).minimumScaleFactor(0.6)
                rule
                imprint("DAILY EDITION", "VOL. 24")
                photo
                captionBlock
                rule
            }.padding(space)
        default:
            HStack(spacing: 0) {
                Color(epHex: "765442").frame(width: 18)
                Color(epHex: "D8B470").frame(width: 3)
                VStack(spacing: 14) {
                    HStack { title; Spacer(); Image(systemName: "bookmark.fill").foregroundStyle(Color(epHex: "AA783E")) }
                    photo.padding(7).background(.white)
                    metadata
                }.padding(space)
            }
        }
    }

    var checkerBand: some View {
        Canvas { context, size in
            let side = size.width / 16
            for i in 0..<32 {
                let row = i / 16
                if (i + row).isMultiple(of: 2) {
                    let box = CGRect(x: CGFloat(i % 16) * side, y: CGFloat(row) * side, width: side, height: side)
                    context.fill(Path(box), with: .color(Color(epHex: "DF9F1B")))
                }
            }
        }.aspectRatio(8, contentMode: .fit).accessibilityHidden(true)
    }

    @ViewBuilder
    var retroCover: some View {
        switch card.template {
        case .movieStub:
            VStack(spacing: 12) {
                imprint("ADMIT ONE", "ROW 03 • SEAT 07")
                photo
                perforation
                captionBlock
            }.padding(space).foregroundStyle(textColor(Color(epHex: "FFE8C3"))).background(paperColor(Color(epHex: "762331")))
        case .instantDate:
            VStack(alignment: .leading, spacing: 12) {
                photo
                HStack {
                    Text("INSTANT").tracking(2)
                    Spacer()
                    if design.showDate { Text(card.createdAt, format: .dateTime.year(.twoDigits).month(.twoDigits).day(.twoDigits)) }
                }.font(.caption.monospaced().bold()).foregroundStyle(textColor(Color(epHex: "B24617")))
                title
                if design.showPlace && !card.place.isEmpty { Text(card.place).font(.caption) }
                track
            }.padding(space).padding(.bottom, space).background(paperColor(Color(epHex: "FFF9EE")))
                .foregroundStyle(textColor(Color(epHex: "392D22"))).padding(9)
        case .blueprint:
            VStack(spacing: 10) {
                imprint("+ CYANOTYPE", "PLATE 01 +")
                photo.padding(6).overlay(Rectangle().strokeBorder(.white.opacity(0.8)))
                captionBlock
                imprint("+", "+")
            }.padding(space).foregroundStyle(textColor(.white))
                .background { paperColor(Color(epHex: "16447B")).overlay { EPPaperTexture(kind: 10, intensity: 0.12, color: .white) } }
        default:
            VStack(spacing: 12) {
                HStack(spacing: 0) {
                    photo
                    VStack(spacing: 8) {
                        Circle().fill(.black).overlay(Circle().fill(Color(epHex: "E7A246")).padding(15))
                            .frame(width: 48, height: 48)
                        Text("33⅓").font(.caption.monospaced())
                    }.frame(width: 62).frame(maxHeight: .infinity).background(Color(epHex: "E6784D"))
                }
                captionBlock
                imprint("STEREO", "SIDE A")
            }.padding(space)
        }
    }

    @ViewBuilder
    var japanCover: some View {
        switch card.template {
        case .moonLetter:
            VStack(spacing: 14) {
                HStack {
                    Text("月 見").tracking(5).font(.system(.title3, design: .serif))
                    Spacer()
                    ForEach(0..<5) { index in
                        Circle().fill(Color(epHex: "ECCC8E"))
                            .overlay(Circle().fill(Color(epHex: "19243B")).offset(x: CGFloat(index - 2) * 5))
                            .clipShape(Circle()).frame(width: 18, height: 18)
                    }
                }
                photo
                captionBlock
            }.padding(space).foregroundStyle(textColor(Color(epHex: "F7E6C8"))).background(paperColor(Color(epHex: "19243B")))
        case .indigoDye:
            VStack(spacing: 0) {
                waveBand
                photo
                captionBlock.padding(space)
                waveBand
            }
        case .redSun:
            HStack(alignment: .top, spacing: 12) {
                VStack(spacing: 15) {
                    Circle().fill(Color(epHex: "CA3B28")).frame(width: 34, height: 34)
                    Text("朝\n日\n畫\n帖").font(.system(.headline, design: .serif)).lineSpacing(8)
                }
                VStack(spacing: 12) { photo; captionBlock }
            }.padding(space)
        default:
            VStack(spacing: 10) {
                HStack(spacing: 6) {
                    ForEach(0..<3) { i in
                        Rectangle().fill(ink.opacity(0.4 + Double(i) * 0.2)).frame(width: 4, height: 34)
                    }
                    Spacer()
                    title
                }
                photo
                rule
                metadata
            }.padding(space)
        }
    }

    var waveBand: some View {
        Canvas { context, size in
            for row in 0..<3 {
                for column in 0..<(Int(size.width / 30) + 3) {
                    let x = CGFloat(column) * 30 - CGFloat(row % 2) * 15
                    for radius in [6.0, 10.0, 14.0] {
                        var arc = Path()
                        arc.addArc(center: CGPoint(x: x, y: 16 + CGFloat(row) * 12), radius: radius,
                                   startAngle: .degrees(180), endAngle: .degrees(360), clockwise: false)
                        context.stroke(arc, with: .color(.white.opacity(0.7)), lineWidth: 1)
                    }
                }
            }
        }.frame(height: 36).background(Color(epHex: "244568")).clipped().accessibilityHidden(true)
    }

    @ViewBuilder
    var galleryCover: some View {
        switch card.template {
        case .collageDuo:
            VStack(spacing: 10) {
                imprint("FRAME 01", "MONO")
                photo
                captionBlock
            }.padding(space).background(paperColor(Color(epHex: "1C2024"))).foregroundStyle(textColor(.white))
        case .triptych:
            VStack(spacing: 8) {
                photo
                rule
                captionBlock.padding(.vertical, 8)
            }.padding(space)
        case .memphis:
            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    Color(epHex: "EF6449")
                    Color(epHex: "FFD25F")
                    Color(epHex: "3554A3")
                }.frame(height: 18)
                HStack(spacing: 0) {
                    Color(epHex: "3554A3").frame(width: 16)
                    photo
                }
                captionBlock.padding(space)
            }
        default:
            VStack(alignment: .leading, spacing: space) {
                photo.padding(space / 2).background(.white).shadow(color: .black.opacity(0.12), radius: 4, y: 2)
                HStack(alignment: .top, spacing: 14) {
                    Text("Nº\n40").font(.caption.monospaced())
                    Rectangle().frame(width: 1, height: 42)
                    captionBlock
                }
            }.padding(space)
        }
    }
}

private extension EPPhotoCover {
    @ViewBuilder
    var keepsakeCover: some View {
        switch card.template {
        case .boardingGate:
            VStack(spacing: 12) {
                imprint("BOARDING PASS", "GATE 41")
                    .padding(12).foregroundStyle(.white).background(Color(epHex: "254B76"))
                photo
                HStack {
                    Text("DEP")
                    rule
                    Image(systemName: "airplane")
                    rule
                    Text("ARR")
                }.font(.caption.monospaced().bold())
                captionBlock
            }.padding(space)
        case .campPatch:
            VStack(spacing: 0) {
                HStack {
                    Image(systemName: "mountain.2.fill")
                    Text("FOREST CAMP").tracking(3).font(.caption.bold())
                    Spacer()
                    Text("42").monospacedDigit()
                }.padding(space)
                photo
                ridge.foregroundStyle(Color(epHex: "315741")).background(Color(epHex: "E0D6AF"))
                captionBlock.padding(space).foregroundStyle(textColor(.white)).background(paperColor(Color(epHex: "315741")))
            }
        case .calendarDay:
            VStack(spacing: 12) {
                HStack(spacing: 12) {
                    if design.showDate {
                        Text(card.createdAt, format: .dateTime.day(.twoDigits))
                            .font(.system(size: compact ? 38 : 54, weight: .black))
                            .foregroundStyle(Color(epHex: "B83232"))
                        VStack(alignment: .leading) {
                            Text(card.createdAt, format: .dateTime.year().month(.wide))
                            Text(card.createdAt, format: .dateTime.weekday(.wide))
                        }.font(.caption.monospaced())
                    }
                    Spacer()
                    Image(systemName: "calendar").font(.title2)
                }
                rule
                photo
                title
                if design.showPlace && !card.place.isEmpty {
                    Text(card.place).font(.caption)
                }
                track
            }.padding(space)
        case .honeyJar:
            VStack(spacing: 12) {
                HStack(spacing: 5) {
                    ForEach(0..<5) { i in
                        Image(systemName: i == 2 ? "hexagon.fill" : "hexagon")
                            .foregroundStyle(Color(epHex: "B46A12"))
                    }
                }
                photo.padding(5).overlay(Rectangle().strokeBorder(Color(epHex: "CD8939"), lineWidth: 2))
                captionBlock.padding(12).background(paperColor(Color(epHex: "FFF4D1")), in: RoundedRectangle(cornerRadius: 16))
                    .foregroundStyle(textColor(Color(epHex: "663A17")))
            }.padding(space)
        case .tvNight:
            VStack(spacing: 14) {
                VStack(spacing: 10) {
                    photo.clipShape(RoundedRectangle(cornerRadius: 22))
                    HStack(spacing: 12) {
                        Text("CHANNEL 45").font(.caption.monospaced())
                        Spacer()
                        ForEach(0..<2) { i in
                            Circle().fill(Color(epHex: "DEC8A6")).frame(width: 23, height: 23)
                                .overlay(Rectangle().frame(width: 2, height: 15).foregroundStyle(.black)
                                    .rotationEffect(.degrees(i == 0 ? 30 : -45)))
                        }
                    }.foregroundStyle(.white)
                }.padding(12).background(Color(epHex: "403832"), in: RoundedRectangle(cornerRadius: 18))
                captionBlock
            }.padding(space)
        case .libraryLoan:
            VStack(alignment: .leading, spacing: 10) {
                imprint("LIBRARY CARD", "No. 046")
                rule
                photo
                HStack {
                    captionBlock
                    Text("借閱").font(.caption.bold()).tracking(2).padding(6)
                        .overlay(Rectangle().strokeBorder(lineWidth: 2)).foregroundStyle(Color(epHex: "A62E2A"))
                        .rotationEffect(.degrees(-8)).fixedSize()
                }
                rule
            }.padding(space)
        case .noren:
            VStack(spacing: 12) {
                HStack(spacing: 4) {
                    ForEach(["小", "店", "日", "和"], id: \.self) { character in
                        Text(character).font(.system(.headline, design: .serif))
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .foregroundStyle(.white).background(Color(epHex: "244962"))
                    }
                }
                photo
                captionBlock
            }.padding(space)
        case .snowPost:
            VStack(spacing: 0) {
                HStack {
                    Image(systemName: "snowflake")
                    Spacer()
                    Text("雪 國  ·  冬 便 り").font(.caption).tracking(2)
                    Spacer()
                    Image(systemName: "snowflake")
                }.padding(space)
                photo
                ridge.foregroundStyle(Color(epHex: "E6F1F5"))
                captionBlock.padding(space).foregroundStyle(textColor(Color(epHex: "243D50"))).background(paperColor(Color(epHex: "E6F1F5")))
            }.foregroundStyle(textColor(.white)).background(paperColor(Color(epHex: "213C57")))
        case .popPrint:
            VStack(alignment: .leading, spacing: space) {
                imprint("PRINT CLUB", "ED. 49")
                photo.background(Color(epHex: "F35C82").offset(x: -7, y: -7))
                    .background(Color(epHex: "2446B5").offset(x: 7, y: 7))
                    .padding(7)
                captionBlock
            }.padding(space)
        default:
            VStack(spacing: 12) {
                imprint("ARCADE", "Nº 50")
                photo.padding(6).background(Color(epHex: "F3D5B0"))
                    .overlay(Rectangle().strokeBorder(Color(epHex: "914A32"), lineWidth: 2))
                HStack(spacing: 8) {
                    ForEach(0..<5) { i in
                        UnevenRoundedRectangle(topLeadingRadius: 25, topTrailingRadius: 25)
                            .fill(Color(epHex: "A04F34").opacity(0.4 + Double(i) * 0.14))
                            .frame(height: CGFloat(16 + i * 4))
                    }
                }
                captionBlock
            }.padding(space)
        }
    }

    var ridge: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            Path { path in
                path.move(to: CGPoint(x: 0, y: 28))
                for (x, y) in [(0.0, 19.0), (0.22, 5.0), (0.40, 17.0), (0.7, 2.0), (1.0, 20.0), (1.0, 28.0)] {
                    path.addLine(to: CGPoint(x: width * x, y: y))
                }
                path.closeSubpath()
            }.fill()
        }.frame(height: 28).accessibilityHidden(true)
    }
}

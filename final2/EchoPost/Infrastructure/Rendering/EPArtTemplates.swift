import SwiftUI

struct EPArtCardLayout: View {
    let card: EPCard
    let imageURL: URL?
    let compact: Bool
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            EPArtComposition(card: card, imageURL: imageURL, compact: compact)
                .frame(height: compact ? 175 : 290).clipped()
            if card.cardDesign.studioOptions.assetVersion >= 2 {
                EPFlagshipFooter(card: card, compact: compact)
            } else {
                EPCardCaption(card: card, compact: compact).padding(compact ? 17 : 26)
            }
        }
    }
}

private struct EPArtComposition: View {
    let card: EPCard
    let imageURL: URL?
    let compact: Bool
    private var ink: Color { card.cardDesign.palette.accent }
    private var secondary: Color { card.cardDesign.palette.printColor }
    private var h: CGFloat { compact ? 175 : 290 }
    private var photo: some View {
        EPCardPicture(card: card, imageURL: imageURL, height: h - 52)
    }

    var body: some View {
        switch card.template {
        case .ukiyo:
            HStack(spacing: 0) {
                EPCardPicture(card: card, imageURL: imageURL, height: h)
                VStack(spacing: 8) {
                    Text("浮\n世\n之\n聲").font(.system(compact ? .headline : .title2, design: .serif))
                    Text("音").font(.caption).padding(7).background(EPStyle.rust).foregroundStyle(.white)
                }.frame(width: compact ? 44 : 64).foregroundStyle(ink)
            }
        case .wabi:
            VStack(alignment: .leading, spacing: 8) {
                photo
                HStack {
                    Circle().fill(secondary).frame(width: 15, height: 15)
                    Text("侘 寂").font(.system(.caption, design: .serif)).tracking(6)
                }.foregroundStyle(ink)
            }.padding(.horizontal, 18)
        case .kissaten:
            VStack(spacing: 8) {
                Text("喫茶 ECHO").font(.system(compact ? .headline : .title, design: .serif, weight: .black)).tracking(4)
                EPCardPicture(card: card, imageURL: imageURL, height: h - 86)
                    .padding(.horizontal, 16)
                Text("OPEN DAILY · 思い出").font(.system(size: 8, design: .monospaced)).tracking(2)
            }.padding(15).foregroundStyle(ink)
        case .seasons:
            VStack(spacing: 10) {
                photo
                HStack {
                    ForEach(["春", "夏", "秋", "冬"], id: \.self) { season in
                        Text(season).frame(maxWidth: .infinity)
                    }
                }.font(.caption).foregroundStyle(ink)
            }.padding(.horizontal, 15)
        case .paris:
            VStack(alignment: .leading, spacing: 8) {
                photo
                Text("Chère mémoire,").font(.system(.title3, design: .serif)).italic().foregroundStyle(ink)
            }.padding(.horizontal, 16)
        case .nouveau:
            EPCardPicture(card: card, imageURL: imageURL, height: h - 48)
                .padding(.horizontal, 26)
                .frame(height: h)
                .background { EPArtNouveauFrame(color: ink) }
        case .deco:
            VStack(spacing: 8) {
                EPCardPicture(card: card, imageURL: imageURL, height: h - 70)
                Text("THE GOLDEN HOUR").font(.system(size: compact ? 8 : 11, design: .serif)).tracking(3)
            }
            .padding(.horizontal, 24).frame(height: h)
            .background { EPDecoLines(color: Color(epHex: "C6A36B")) }
        case .secret:
            HStack(spacing: 12) {
                EPCardPicture(card: card, imageURL: imageURL, height: h - 26)
                EPWaxSeal(color: ink).frame(width: compact ? 38 : 56, height: compact ? 38 : 56)
            }.padding(.horizontal, 14)
        case .swiss:
            HStack(alignment: .top, spacing: 0) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("01").font(.system(size: compact ? 45 : 80, weight: .black))
                    Text("SOUND\nIN\nPLACE").font(.system(compact ? .caption : .title3, weight: .bold))
                    Spacer()
                }.frame(width: compact ? 74 : 120).padding(15)
                EPCardPicture(card: card, imageURL: imageURL, height: h).clipShape(Rectangle())
            }.foregroundStyle(ink)
        case .bauhaus:
            VStack(spacing: 8) {
                HStack(spacing: 10) {
                    Circle().fill(Color(epHex: "CE443D")).frame(width: 20, height: 20)
                    Rectangle().fill(Color(epHex: "E9BD49")).frame(width: 34, height: 20)
                    Spacer()
                    Text("SOUND FORM").font(.headline.bold()).foregroundStyle(ink)
                }
                photo
            }.padding(.horizontal, 14)
        case .editorial:
            VStack(alignment: .leading, spacing: 6) {
                Text("the everyday").font(.system(size: compact ? 26 : 34, weight: .light, design: .serif))
                    .tracking(-1).foregroundStyle(ink)
                photo
            }.padding(.horizontal, 16)
        case .brutalist:
            VStack(spacing: 0) {
                HStack { Text("HEAR."); Spacer(); Text("001") }.font(.system(compact ? .title2 : .largeTitle, weight: .black))
                    .padding(.horizontal, 12).background(ink).foregroundStyle(card.cardDesign.palette.paper)
                HStack(spacing: 0) {
                    EPCardPicture(card: card, imageURL: imageURL, height: h * 0.72)
                    Text("此\n刻").font(.system(compact ? .title : .largeTitle, weight: .black)).padding(12)
                }
            }.foregroundStyle(ink)
        case .scrapbook:
            VStack(spacing: 10) {
                photo.padding(.horizontal, 8).background(.white)
                HStack {
                    EPTape(color: secondary).frame(height: 20)
                    Text("keep this moment").font(.system(.caption, design: .serif)).italic()
                }
            }.padding(.horizontal, 16)
        case .pressed:
            HStack(spacing: 8) {
                EPPressedStem(color: ink).frame(width: compact ? 48 : 76).clipped()
                EPCardPicture(card: card, imageURL: imageURL, height: h - 30)
            }.padding(.horizontal, 15)
        case .riso:
            VStack(spacing: 8) {
                photo
                HStack {
                    Circle().fill(Color(epHex: "E36C77")).frame(width: 22, height: 22)
                    Text("PRINT A MEMORY").font(.headline.bold()).foregroundStyle(Color(epHex: "466DA5"))
                }
            }.padding(.horizontal, 12)
        case .papercut:
            VStack(spacing: 4) {
                photo
            }
        case .vinyl:
            HStack(spacing: 12) {
                EPCardPicture(card: card, imageURL: imageURL, height: h - 24)
                VStack {
                    ZStack {
                        Circle().fill(Color(white: 0.10))
                        if card.cardDesign.studioOptions.wave == .vinyl && card.cardDesign.showWaveform && !card.waveform.isEmpty {
                            EPArtWave(samples: card.waveform, style: .vinyl, color: .white)
                        } else {
                            ForEach(0..<4) { i in
                                Circle().strokeBorder(.white.opacity(0.2)).padding(CGFloat(i) * 4 + 4)
                            }
                        }
                        Circle().fill(secondary).padding(compact ? 20 : 29)
                        Circle().fill(card.cardDesign.palette.paper).frame(width: 5, height: 5)
                    }.frame(width: compact ? 60 : 88, height: compact ? 60 : 88)
                    Text("SIDE A").font(.caption2.monospaced())
                }
            }.padding(.horizontal, 12)
        case .soundprint, .score, .frequency:
            VStack(spacing: 6) {
                photo
                HStack(spacing: 12) {
                    Text(card.template == .soundprint ? "SOUNDPRINT" : card.template == .score ? "SCORE" : "FM 88.0")
                        .font(.caption2.monospaced()).tracking(1)
                }
            }.padding(.horizontal, 14)
        case .cinema:
            VStack(spacing: 0) {
                Text("ECHOPOST PICTURES").font(.system(size: 8, design: .monospaced)).tracking(3).padding(10)
                EPCardPicture(card: card, imageURL: imageURL, height: h * 0.65)
                Text("「 你聽見的，是我今天的世界。 」").font(.system(.caption, design: .serif)).padding(10)
            }.background(.black).foregroundStyle(.white)
        case .contact:
            VStack(spacing: 8) {
                photo
                Text("01  ▷  CONTACT SHEET").font(.caption2.monospaced()).tracking(2).foregroundStyle(.orange)
            }.padding(.horizontal, 13).frame(height: h).background(Color(white: 0.12))
        case .explorer:
            HStack(spacing: 0) {
                EPCardPicture(card: card, imageURL: imageURL, height: h)
                VStack(alignment: .leading, spacing: 13) {
                    Image(systemName: "location.north")
                    Text("FIELD\nRECORDING")
                        .font(.system(size: compact ? 8 : 11, weight: .bold, design: .monospaced))
                        .fixedSize(horizontal: false, vertical: true)
                    Divider()
                    Text("No. 036\nLOCAL TIME")
                        .font(.system(size: compact ? 6 : 8, design: .monospaced))
                        .fixedSize(horizontal: false, vertical: true)
                    }.padding(12).frame(width: compact ? 75 : 115)
            }.foregroundStyle(ink)
        case .dream:
            VStack(spacing: 8) {
                photo
                Text("a little day dreaming").font(.system(.headline, design: .serif)).italic()
            }.padding(.horizontal, 12)
                .background(LinearGradient(colors: [secondary.opacity(0.2), .clear], startPoint: .topLeading, endPoint: .bottomTrailing))
        default:
            EPCardPicture(card: card, imageURL: imageURL, height: h)
        }
    }
}

private struct EPTape: View {
    let color: Color
    var body: some View { Rectangle().fill(color.opacity(0.7)).frame(width: 70, height: 20).rotationEffect(.degrees(-12)) }
}

private struct EPWaxSeal: View {
    let color: Color
    var body: some View {
        Circle().fill(color).overlay(Circle().inset(by: 5).strokeBorder(.white.opacity(0.35), lineWidth: 1))
            .overlay(Text("EP").font(.system(.headline, design: .serif)).foregroundStyle(.white))
            .shadow(color: .black.opacity(0.18), radius: 3, y: 3)
    }
}

private struct EPArtNouveauFrame: View {
    let color: Color
    var body: some View {
        Canvas { context, size in
            for i in 0..<4 {
                let inset = Double(i) * 5 + 8
                let rect = CGRect(origin: .zero, size: size).insetBy(dx: inset, dy: inset)
                context.stroke(Path(ellipseIn: rect), with: .color(color.opacity(0.65 - Double(i) * 0.12)), lineWidth: 1)
            }
            for i in 0..<8 {
                let angle = Double(i) * .pi / 4
                let x = size.width / 2 + cos(angle) * size.width * 0.42
                let y = size.height / 2 + sin(angle) * size.height * 0.42
                context.fill(Path(ellipseIn: CGRect(x: x - 3, y: y - 7, width: 6, height: 14)), with: .color(color.opacity(0.7)))
            }
        }.allowsHitTesting(false).accessibilityHidden(true)
    }
}

private struct EPDecoLines: View {
    let color: Color
    var body: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            for i in 0..<20 {
                let a = Double(i) * .pi * 2 / 20
                var p = Path()
                p.move(to: CGPoint(x: center.x + cos(a) * size.width * 0.28, y: center.y + sin(a) * size.height * 0.3))
                p.addLine(to: CGPoint(x: center.x + cos(a) * size.width * 0.49, y: center.y + sin(a) * size.height * 0.49))
                context.stroke(p, with: .color(color.opacity(0.7)), lineWidth: 1)
            }
        }.allowsHitTesting(false).accessibilityHidden(true)
    }
}

private struct EPPressedStem: View {
    let color: Color
    var body: some View {
        Canvas { context, size in
            var stem = Path(); stem.move(to: CGPoint(x: size.width * 0.4, y: size.height))
            stem.addQuadCurve(to: CGPoint(x: size.width * 0.6, y: 10), control: CGPoint(x: 0, y: size.height * 0.4))
            context.stroke(stem, with: .color(color), lineWidth: 1)
            for i in 1...5 {
                let x = size.width * (i.isMultiple(of: 2) ? 0.28 : 0.50)
                let y = size.height * Double(i) / 7
                context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: size.width * 0.3, height: 12)), with: .color(color.opacity(0.4)))
            }
        }.padding(9).accessibilityHidden(true)
    }
}

struct EPPrintMask: Shape {
    let template: EPTemplate?
    func path(in rect: CGRect) -> Path {
        let r = min(rect.width, rect.height)
        switch template {
        case .nouveau, .kissaten:
            let top = template == .nouveau ? r * 0.48 : r * 0.20
            return UnevenRoundedRectangle(topLeadingRadius: top, bottomLeadingRadius: 3, bottomTrailingRadius: 3, topTrailingRadius: top).path(in: rect)
        case .soundprint: return Path(ellipseIn: rect)
        case .deco, .riso:
            let corner = r * (template == .deco ? 0.12 : 0.22)
            var path = Path()
            path.move(to: CGPoint(x: rect.minX + corner, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - corner))
            path.addLine(to: CGPoint(x: rect.maxX - corner, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + corner))
            path.closeSubpath()
            return path
        case .bauhaus: return UnevenRoundedRectangle(topLeadingRadius: r * 0.6, bottomTrailingRadius: r * 0.6).path(in: rect)
        default: return Path(rect)
        }
    }
}

struct EPReverseHeading: View {
    let card: EPCard
    private var accent: Color { card.cardDesign.palette.accent }
    var body: some View {
        HStack(spacing: 10) {
            switch card.template {
            case .vinyl, .soundprint, .midnight, .dream:
                Text(card.template == .vinyl ? "SIDE B" : "SOUND LETTER").font(.caption.monospaced().bold())
                Spacer()
                if card.cardDesign.showWaveform && !card.waveform.isEmpty {
                    EPArtWave(samples: card.waveform, style: card.cardDesign.studioOptions.wave, color: accent).frame(width: 76, height: 48)
                }
            case .swiss, .bauhaus, .riso:
                Text("02").font(.largeTitle.weight(.black))
                Rectangle().frame(width: 2, height: 32)
                Text("POST / CARD").font(.caption.bold())
                Spacer()
                if card.template == .bauhaus { Circle().fill(card.cardDesign.palette.printColor).frame(width: 24) }
            case .ukiyo, .kissaten, .wabi:
                Text(card.template == .ukiyo ? "絵 葉 書" : card.template == .wabi ? "余 白" : "喫 茶 通 信").font(.system(.headline, design: .serif)).tracking(4)
                Spacer()
                Text("音").padding(5).overlay(Rectangle().stroke()).foregroundStyle(accent)
            case .paris, .nouveau, .deco, .met436535:
                Image(systemName: card.template == .deco ? "diamond" : "leaf")
                Spacer()
                Text("Carte postale").font(.system(.headline, design: .serif)).italic()
                Spacer()
                Image(systemName: card.template == .deco ? "diamond" : "leaf").scaleEffect(x: -1, y: 1)
            case .cinema:
                Text("SCENE 02").font(.headline.monospaced())
                Spacer()
                Image(systemName: "film")
            default:
                Text("POSTCARD").font(.caption.monospaced()).tracking(4)
                Spacer()
                EPStamp(motif: card.cardDesign.stamp, tint: accent).scaleEffect(0.65).frame(width: 52, height: 52)
            }
        }
    }
}

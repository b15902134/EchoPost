import SwiftUI

extension EPPalette {
    var accent: Color { Color(epHex: swatches[4]) }
    var paper: Color { Color(epHex: swatches[0]) }
}

extension EPCardTypeface {
    var fontDesign: Font.Design {
        switch self { case .editorial, .classic, .slanted, .airy: .serif; case .rounded, .humanist: .rounded; case .typewriter, .technical: .monospaced; case .modern, .poster: .default }
    }
}

struct EPCardPicture: View {
    let card: EPCard
    let imageURL: URL?
    var height: CGFloat
    var body: some View {
        EPPostcardPhoto(card: card, imageURL: imageURL)
            .frame(height: height)
            .saturation(card.cardDesign.filter.saturation)
            .contrast(card.cardDesign.filter.contrast)
            .brightness(card.cardDesign.filter.brightness + (card.cardDesign.studioOptions.edition == 6 ? card.cardDesign.studioOptions.exposure ?? 0 : 0))
            .opacity(card.cardDesign.studioOptions.edition == 6 ? card.cardDesign.studioOptions.photoOpacity ?? 1 : 1)
            .overlay(card.cardDesign.filter.tint.allowsHitTesting(false))
            .overlay { EPPhotoFrameArt(style: card.cardDesign.photoFrame ?? .plain) }
            .clipped()
            .clipShape(EPPrintMask(template: card.cardDesign.studioOptions.edition == 6 ? card.template : nil))
    }
}

struct EPCardCaption: View {
    let card: EPCard
    var compact = false
    var light = false
    var centered = false
    var showsNames = true
    var showsDescription = true
    private var color: Color { light ? .white : card.cardDesign.palette.accent }
    private var isCentered: Bool { centered || card.cardDesign.centered }

    var body: some View {
        VStack(alignment: isCentered ? .center : .leading, spacing: compact ? 7 : 11) {
            if card.cardDesign.sticker != .none {
                Image(systemName: card.cardDesign.sticker.symbol).foregroundStyle(color)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            Text(card.displayTitle)
                .font(card.cardDesign.headingFont(compact: compact))
                .tracking(card.cardDesign.studioOptions.tracking)
                .lineSpacing(card.cardDesign.studioOptions.lineSpacing)
                .lineLimit(compact ? 2 : nil)
                .fixedSize(horizontal: false, vertical: true)
                .multilineTextAlignment(isCentered ? .center : .leading)
            if !card.cardDesign.caption.isEmpty {
                Text(card.cardDesign.caption).font(card.cardDesign.writingFont(.caption))
                    .fixedSize(horizontal: false, vertical: true)
                    .multilineTextAlignment(isCentered ? .center : .leading)
            }
            EPFrontDetails(card: card, compact: compact, showsNames: showsNames, showsDescription: showsDescription)
            if card.cardDesign.showPlace || card.cardDesign.showDate {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) { EPCardMetadata(card: card) }
                    VStack(alignment: isCentered ? .center : .leading, spacing: 5) { EPCardMetadata(card: card) }
                }
                .font(.caption2).opacity(0.8)
            }
        }
        .frame(maxWidth: .infinity, alignment: isCentered ? .center : .leading)
        .foregroundStyle(color)
    }
}

struct EPFrontDetails: View {
    let card: EPCard
    let compact: Bool
    var showsNames = true
    var showsDescription = true

    var body: some View {
        let sender = card.sender.trimmingCharacters(in: .whitespacesAndNewlines)
        let recipient = card.recipient.trimmingCharacters(in: .whitespacesAndNewlines)
        let category = card.category.trimmingCharacters(in: .whitespacesAndNewlines)
        let description = card.soundDescription.trimmingCharacters(in: .whitespacesAndNewlines)
        let hasNames = showsNames && (!sender.isEmpty || !recipient.isEmpty)

        if !category.isEmpty || hasNames {
            HStack(spacing: 7) {
                if !category.isEmpty {
                    Text(category)
                        .fontWeight(.medium)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(.foreground.opacity(0.09), in: Capsule())
                        .layoutPriority(1)
                }
                if hasNames {
                    if !sender.isEmpty {
                        Text(String(localized: "寄件人 \(sender)", bundle: EPInterfaceLanguage.bundle))
                    }
                    if !recipient.isEmpty {
                        Text(String(localized: "收件人 \(recipient)", bundle: EPInterfaceLanguage.bundle))
                    }
                }
            }
            .font(.caption2)
            .lineLimit(compact ? 1 : 2)
            .fixedSize(horizontal: false, vertical: true)
        }
        if showsDescription && !description.isEmpty && description != card.cardDesign.caption {
            Label {
                Text(description)
                    .lineLimit(compact ? 1 : 2)
                    .fixedSize(horizontal: false, vertical: true)
            } icon: {
                Image(systemName: "headphones")
            }
            .font(card.cardDesign.writingFont(.caption))
            .opacity(0.9)
        }
    }
}

struct EPCardMetadata: View {
    let card: EPCard
    var body: some View {
        if card.cardDesign.showPlace {
            Label(card.place.isEmpty ? String(localized: "某個值得記住的地方", bundle: EPInterfaceLanguage.bundle) : card.place, systemImage: "mappin")
                .lineLimit(1)
        }
        if card.cardDesign.showDate {
            Text(card.createdAt, format: .dateTime.year().month().day()).monospacedDigit()
        }
    }
}

// Measure both faces at the same width so long messages expand both sides equally.
private struct EPPostcardLayout: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width.flatMap { $0.isFinite ? $0 : nil } ?? 360
        let natural = ProposedViewSize(width: width, height: nil)
        let height = subviews.map { $0.sizeThatFits(natural).height }.max() ?? 0
        return CGSize(width: width, height: ceil(height))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for face in subviews {
            face.place(at: bounds.origin, anchor: .topLeading, proposal: ProposedViewSize(bounds.size))
        }
    }
}

struct EPPostcardSides<Front: View>: View {
    let card: EPCard
    let back: Bool
    var audio: EPAudio? = nil
    var audioURL: URL? = nil
    @ViewBuilder let front: Front

    var body: some View {
        EPPostcardLayout {
            front.opacity(back ? 0 : 1).allowsHitTesting(!back).accessibilityHidden(back)
            EPPostcardBack(card: card, audio: audio, audioURL: audioURL)
                .opacity(back ? 1 : 0).allowsHitTesting(back).accessibilityHidden(!back)
        }
    }
}

struct EPPostcardFront: View {
    let card: EPCard
    let imageURL: URL?
    var compact = false
    @Environment(\.epHideDesignLayers) private var hideDesignLayers

    var body: some View {
        VStack(spacing: 0) {
            if card.template.museumCover != nil || card.template.webArtwork != nil || EPTemplate.legacyCovers.contains(card.template) {
                EPPhotoCover(card: card, imageURL: imageURL, compact: compact)
            } else if card.cardDesign.studioOptions.photoStyle != nil {
                EPPhotoFirstCard(card: card, imageURL: imageURL, compact: compact)
            } else {
                EPCardLayout(card: card, imageURL: imageURL, compact: compact)
            }
            if card.hasSound && card.cardDesign.showWaveform && card.template.museumCover == nil &&
                card.template.webArtwork == nil && !EPTemplate.legacyCovers.contains(card.template) {
                EPFrontTrack(card: card, compact: compact)
                    .modifier(EPObjectTarget(object: .waveform))
            }
        }
            .frame(maxWidth: .infinity, maxHeight: compact ? nil : .infinity)
            .padding(card.cardDesign.studioOptions.border == 0 ? 0 : 14)
            .background {
                ZStack {
                    card.cardDesign.palette.paper
                    EPGradientOverlay(options: card.cardDesign.studioOptions)
                    EPPaperTexture(kind: card.cardDesign.studioOptions.paper, intensity: card.cardDesign.studioOptions.grain, color: card.cardDesign.palette.accent)
                    EPBorderArt(kind: card.cardDesign.studioOptions.border, color: card.cardDesign.palette.accent)
                }.allowsHitTesting(false)
            }
            .overlay {
                if !hideDesignLayers {
                    EPLayerCanvas(layers: card.cardDesign.studioOptions.layers, design: card.cardDesign).allowsHitTesting(false)
                }
            }
            .overlay(alignment: .topTrailing) {
                if card.usePhotoStamp == true, imageURL != nil {
                    EPPhotoStamp(url: imageURL, template: card.template, compact: compact)
                        .padding(compact ? 9 : 16).allowsHitTesting(false)
                }
            }
            .background(.white)
            .clipShape(RoundedRectangle(cornerRadius: card.template == .everyday ? 22 : 7))
            .overlay(RoundedRectangle(cornerRadius: card.template == .everyday ? 22 : 7).strokeBorder(EPStyle.line.opacity(0.7)))
            .shadow(color: EPStyle.ink.opacity(0.10), radius: compact ? 8 : 16, x: 0, y: 7)
            .foregroundStyle(card.cardDesign.palette.accent)
            .environment(\.colorScheme, .light)
            .dynamicTypeSize(.large)
    }
}

struct EPFrontTrack: View {
    let card: EPCard
    let compact: Bool

    private var options: EPStudioOptions { card.cardDesign.studioOptions }

    private var waveform: some View {
        // Inherit the surrounding caption ink unless the author picked a wave color.
        Rectangle()
            .fill(options.waveColor.map { AnyShapeStyle(Color(epHex: $0)) } ?? AnyShapeStyle(.foreground))
            .frame(height: compact ? 26 : 36)
            .mask {
                EPArtWave(weight: options.waveWeight ?? 1,
                          samples: card.waveform,
                          style: options.wave, color: .white)
            }
            .opacity(card.waveform.isEmpty ? 0.45 : 1)
            .accessibilityHidden(true)
    }

    private var duration: some View {
        Text(EPTime.string(card.duration))
            .font(.system(.caption, design: .monospaced, weight: .medium))
            .fixedSize()
    }

    var body: some View {
        HStack(spacing: compact ? 8 : 12) {
            switch card.template {
            case .boardingGate, .portPass, .movieStub, .alpinePass, .libraryLoan:
                duration
                Divider().frame(height: 22)
                waveform
            case .nightStack, .filmLab, .instantDate, .tripPrints, .tvNight:
                waveform
                duration.padding(.horizontal, 5).padding(.vertical, 3)
                    .overlay(RoundedRectangle(cornerRadius: 3).strokeBorder().opacity(0.45))
            case .recordSleeve:
                waveform.frame(width: compact ? 40 : 52)
                Rectangle().frame(height: 1).opacity(0.4)
                duration
            default:
                waveform
                duration
            }
        }
        .padding(.horizontal, EPTemplate.classics.contains(card.template) ? 16 : 0)
        .padding(.vertical, compact ? 3 : 5)
    }
}

private struct EPCardLayout: View {
    let card: EPCard
    let imageURL: URL?
    let compact: Bool
    private var height: CGFloat { compact ? 145 : 235 }

    var body: some View {
        switch card.template {
        case .midnight:
            VStack(spacing: 0) {
                EPCardPicture(card: card, imageURL: imageURL, height: height)
                VStack(alignment: .leading, spacing: 16) {
                    Text("AFTER HOURS · SOUND LETTER")
                        .font(.system(.caption2, design: .monospaced)).tracking(2).foregroundStyle(.white.opacity(0.8))
                    EPCardCaption(card: card, compact: compact, light: true)
                }.padding(compact ? 17 : 25)
            }.background {
                Color(epHex: "171D29").overlay { EPPaperTexture(kind: card.cardDesign.studioOptions.paper, intensity: card.cardDesign.studioOptions.grain, color: .white) }
            }
        case .journal:
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("FIELD NOTES").font(.caption.monospaced()).tracking(2)
                    Spacer()
                    Image(systemName: "paperclip")
                }
                HStack(alignment: .top, spacing: 15) {
                    EPCardCaption(card: card, compact: compact).frame(maxWidth: .infinity)
                    EPCardPicture(card: card, imageURL: imageURL, height: height)
                        .frame(maxWidth: .infinity)
                }
                Rectangle().fill(card.cardDesign.palette.accent.opacity(0.25)).frame(height: 1)
                Text("A SMALL MOMENT, KEPT FOREVER.").font(.system(size: 8, design: .monospaced)).tracking(1)
            }
            .padding(compact ? 14 : 23)
        case .ticket:
            HStack(spacing: 0) {
                VStack(spacing: 0) {
                    EPCardPicture(card: card, imageURL: imageURL, height: height)
                    EPCardCaption(card: card, compact: compact).padding(compact ? 14 : 21)
                }
                .overlay(alignment: .trailing) {
                    Rectangle().stroke(style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                        .frame(width: 1).foregroundStyle(card.cardDesign.palette.accent.opacity(0.4)).padding(.vertical, 12)
                }
                VStack(spacing: 16) {
                    Image(systemName: "ticket")
                    Text("ONE\nWAY").font(.system(size: compact ? 8 : 11, weight: .bold, design: .monospaced)).multilineTextAlignment(.center).fixedSize()
                    Image(systemName: "barcode").font(.title)
                }.frame(width: compact ? 44 : 65).padding(.vertical, 20)
            }
        case .botanical:
            VStack(spacing: 16) {
                HStack { Image(systemName: "leaf"); Spacer(); Text("BOTANICAL LETTER").tracking(2); Spacer(); Image(systemName: "leaf") }
                    .font(.system(.caption2, design: .monospaced))
                EPCardPicture(card: card, imageURL: imageURL, height: height)
                EPCardCaption(card: card, compact: compact, centered: true)
                Image(systemName: "laurel.leading").font(.title2).accessibilityHidden(true)
            }.padding(compact ? 16 : 27)
        case .cassette:
            EPCassettePostcard(card: card, imageURL: imageURL, compact: compact)
        case .film:
            VStack(spacing: 0) {
                EPFilmPerforations()
                Text("35 MM · A MOMENT IN SOUND").font(.system(.caption2, design: .monospaced)).tracking(2)
                    .foregroundStyle(.white.opacity(0.7)).padding(10)
                EPCardPicture(card: card, imageURL: imageURL, height: height)
                EPCardCaption(card: card, compact: compact, light: true).padding(compact ? 16 : 24)
                EPFilmPerforations()
            }.background {
                Color(red: 0.12, green: 0.14, blue: 0.14).overlay { EPPaperTexture(kind: card.cardDesign.studioOptions.paper, intensity: card.cardDesign.studioOptions.grain, color: .white) }
            }
        case .gallery:
            VStack(spacing: 20) {
                Text("THE ART OF REMEMBERING").font(.system(size: 8, design: .monospaced)).tracking(3)
                EPCardPicture(card: card, imageURL: imageURL, height: height).padding(.horizontal, compact ? 2 : 12)
                EPCardCaption(card: card, compact: compact, centered: true)
                Rectangle().fill(card.cardDesign.palette.accent).frame(width: 28, height: 1)
            }.padding(compact ? 21 : 36)
        case .polaroid:
            VStack(spacing: 0) {
                EPCardPicture(card: card, imageURL: imageURL, height: compact ? 175 : 285)
                    .padding(10)
                EPCardCaption(card: card, compact: compact, centered: true)
                    .padding(.horizontal, 20).padding(.top, 10).padding(.bottom, compact ? 25 : 38)
            }
        case .voyage, .everyday, .nature, .airmail:
            VStack(spacing: 0) {
                if card.template == .airmail {
                    EPAirmailEdge()
                    HStack { Text("PAR AVION"); Spacer(); Text(String(localized: "郵寄一段聲音", bundle: EPInterfaceLanguage.bundle)) }
                        .font(.caption2.monospaced()).tracking(2).padding(14)
                }
                EPCardPicture(card: card, imageURL: imageURL, height: height)
                EPCardCaption(card: card, compact: compact).padding(compact ? 16 : 23)

                if card.template == .airmail { EPAirmailEdge() }
                if card.template == .nature {
                    HStack(spacing: 8) { Image(systemName: "leaf"); Text("COLLECT LITTLE WONDERS").tracking(2) }
                        .font(.system(size: 8, design: .monospaced)).padding(.bottom, 16).frame(maxWidth: .infinity)

                }
            }.padding(card.template == .everyday ? 16 : card.template == .voyage ? 8 : 0)
        default:
            EPArtCardLayout(card: card, imageURL: imageURL, compact: compact)
        }
    }
}

private struct EPCassettePostcard: View {
    let card: EPCard
    let imageURL: URL?
    let compact: Bool
    private let shell = Color(epHex: "252C30")
    private let label = Color(epHex: "FFF1D5")

    var body: some View {
        VStack(spacing: compact ? 13 : 20) {
            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    Text("A").font(.system(.headline, design: .rounded).bold())
                        .foregroundStyle(label).frame(width: 25, height: 25)
                        .background(shell, in: RoundedRectangle(cornerRadius: 5))
                    Text("ECHO MIX").font(.system(.caption, design: .monospaced).bold()).tracking(2)
                    Spacer()
                    Text("C–60").font(.system(.caption, design: .monospaced).bold())
                }
                .foregroundStyle(shell).padding(9).background(label)
                EPCardPicture(card: card, imageURL: imageURL, height: compact ? 136 : 220)
                VStack(spacing: 0) {
                    Color(epHex: "E36044")
                    Color(epHex: "F5AE48")
                    Color(epHex: "68ADA5")
                }.frame(height: compact ? 9 : 15)
                EPCassetteTransport()
                    .frame(height: compact ? 44 : 62)
                    .padding(.vertical, compact ? 7 : 10)
                    .background(shell)
            }
            .clipShape(RoundedRectangle(cornerRadius: 9))
            .padding(compact ? 7 : 10)
            .background(shell.gradient, in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(.black.opacity(0.3)))
            .shadow(color: .black.opacity(0.16), radius: 4, y: 3)
            EPCardCaption(card: card, compact: compact)
                .padding(.horizontal, compact ? 3 : 6)
        }
        .padding(compact ? 12 : 19)
    }
}

private struct EPCassetteTransport: View {
    var body: some View {
        Canvas { context, size in
            let unit = min(size.height, size.width / 3.8)
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            context.translateBy(x: center.x, y: center.y)
            context.scaleBy(x: unit, y: unit)
            let slot = Path(roundedRect: CGRect(x: -1.65, y: -0.5, width: 3.3, height: 1), cornerRadius: 0.5)
            context.fill(slot, with: .color(Color(epHex: "101619")))
            context.stroke(slot, with: .color(.white.opacity(0.26)), lineWidth: 0.02)
            let window = Path(roundedRect: CGRect(x: -0.61, y: -0.21, width: 1.22, height: 0.42), cornerRadius: 0.07)
            context.fill(window, with: .color(Color(epHex: "879D98")))
            for tick in -5...5 {
                let height = tick.isMultiple(of: 5) ? 0.19 : 0.09
                context.fill(Path(CGRect(x: Double(tick) * 0.1, y: -0.21, width: 0.018, height: height)), with: .color(.black.opacity(0.75)))
            }
            for direction in [-1.0, 1.0] {
                var reel = context
                reel.translateBy(x: direction * 1.14, y: 0)
                let rim = Path(ellipseIn: CGRect(x: -0.37, y: -0.37, width: 0.74, height: 0.74))
                reel.fill(rim, with: .color(Color(epHex: "FFF1D5")))
                reel.fill(Path(ellipseIn: CGRect(x: -0.23, y: -0.23, width: 0.46, height: 0.46)), with: .color(.black))
                for _ in 0..<6 {
                    reel.fill(Path(CGRect(x: -0.043, y: -0.25, width: 0.086, height: 0.12)), with: .color(Color(epHex: "FFF1D5")))
                    reel.rotate(by: .degrees(60))
                }
            }
        }.accessibilityHidden(true)
    }
}

private struct EPFilmPerforations: View {
    var body: some View {
        GeometryReader { geometry in
            Path { path in
                for index in 0..<Int(geometry.size.width / 22) {
                    path.addRoundedRect(in: CGRect(x: CGFloat(index) * 22 + 6, y: 3, width: 10, height: 7), cornerSize: CGSize(width: 2, height: 2))
                }
            }.fill(EPStyle.paper.opacity(0.85))
        }.frame(height: 13).accessibilityHidden(true)
    }
}

extension EnvironmentValues {
    @Entry var epEditorSession: EPEditorSession? = nil
}

struct EPObjectTarget: ViewModifier {
    @Environment(\.epEditorSession) private var session
    let object: EPEditorSelection
    func body(content: Content) -> some View {
        if let session {
            content.contentShape(Rectangle()).onTapGesture { session.inspect(object) }
        } else { content }
    }
}

struct EPPostcardBack: View {
    let card: EPCard
    var audio: EPAudio? = nil
    var audioURL: URL? = nil
    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            HStack {
                if card.cardDesign.studioOptions.edition == 6 {
                    EPReverseHeading(card: card)
                } else {
                    Text("POSTCARD").font(.caption.monospaced()).tracking(4)
                    Spacer()
                }
            }
            Rectangle().fill(card.cardDesign.palette.accent.opacity(0.25)).frame(height: 1)
            Text("To. \(card.recipient.isEmpty ? String(localized: "未來再讀到這裡的人", bundle: EPInterfaceLanguage.bundle) : card.recipient)").font(card.cardDesign.writingFont(.headline))
            Text(card.message.isEmpty ? String(localized: "這一刻的心情，都留在聲音裡了。", bundle: EPInterfaceLanguage.bundle) : card.message)
                .font(card.cardDesign.writingFont(.body))
                .tracking(card.cardDesign.studioOptions.tracking)
                .lineSpacing(card.cardDesign.studioOptions.lineSpacing + 4).textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: 120, maxHeight: .infinity, alignment: .topLeading)
                .background {
                    if card.cardDesign.ruledBack {
                        GeometryReader { geometry in
                            Path { path in
                                for y in stride(from: CGFloat(29), to: geometry.size.height, by: 34) {
                                    path.move(to: CGPoint(x: 0, y: y)); path.addLine(to: CGPoint(x: geometry.size.width, y: y))
                                }
                            }.stroke(card.cardDesign.palette.accent.opacity(0.10), lineWidth: 0.7)
                        }
                    }
                }
                .modifier(EPObjectTarget(object: .typography))
            Text("From. \(card.sender.isEmpty ? String(localized: "當時的自己", bundle: EPInterfaceLanguage.bundle) : card.sender)")
                .font(card.cardDesign.writingFont(.body))
                .frame(maxWidth: .infinity, alignment: .trailing)
            if !card.cardDesign.caption.isEmpty {
                Text(card.cardDesign.caption).font(.caption).italic()
            }
            if card.audioFile != nil || card.duration > 0 || !card.waveform.isEmpty {
                EPBackTrack(card: card, audio: audio, url: audioURL).modifier(EPObjectTarget(object: .waveform))
            }
            Divider()
            HStack { EPCardMetadata(card: card) }.font(.caption2)
        }
        .padding(25).foregroundStyle(card.cardDesign.palette.accent)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background {
            card.cardDesign.palette.paper.overlay {
                EPPaperTexture(kind: card.cardDesign.studioOptions.paper, intensity: card.cardDesign.studioOptions.grain, color: card.cardDesign.palette.accent)
            }
        }
        .background(.white)
        .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(EPStyle.line))
        .clipShape(RoundedRectangle(cornerRadius: 7))
        .environment(\.colorScheme, .light)
            .dynamicTypeSize(.large)
    }
}

private struct EPBackTrack: View {
    let card: EPCard
    let audio: EPAudio?
    let url: URL?

    var body: some View {
        let active = card.audioFile != nil && audio?.activeFile == card.audioFile
        let playing = active && audio?.playing == true
        let progress = active ? audio?.progress ?? 0 : 0
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                if let audio, let url {
                    Button { audio.play(url) } label: {
                        Image(systemName: playing ? "pause.fill" : "play.fill")
                            .frame(width: 44, height: 44)
                            .background(card.cardDesign.palette.accent.opacity(0.12), in: Circle())
                    }
                    .buttonStyle(.plain)
                    .disabled(audio.recordingBusy || audio.preparingPlayback)
                    .accessibilityLabel(playing ? String(localized: "暫停聲音", bundle: EPInterfaceLanguage.bundle) : String(localized: "播放聲音", bundle: EPInterfaceLanguage.bundle))
                    .accessibilityIdentifier("playPostcard")
                }
                if card.cardDesign.showWaveform {
                    EPArtWave(weight: card.cardDesign.studioOptions.waveWeight ?? 1, samples: card.waveform,
                              style: card.cardDesign.studioOptions.wave,
                              color: card.cardDesign.studioOptions.waveColor.map { Color(epHex: $0) } ?? card.cardDesign.palette.accent, progress: progress)
                        .frame(height: 44)
                } else {
                    Text(String(localized: "聲音明信片", bundle: EPInterfaceLanguage.bundle)).font(.caption)
                    Spacer()
                }
                Text(EPTime.string(card.duration)).font(.caption.monospacedDigit())
            }.frame(minHeight: 44)
            if let audio, url != nil {
                Slider(value: Binding(get: { progress }, set: { audio.seek($0) }), in: 0...1)
                    .disabled(!active).tint(card.cardDesign.palette.accent)
                    .accessibilityLabel(String(localized: "播放進度", bundle: EPInterfaceLanguage.bundle))
            }
            if !card.soundDescription.isEmpty {
                Text(card.soundDescription).font(card.cardDesign.writingFont(.caption))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

private struct EPTemplateShowcase: View {
    let template: EPTemplate
    private var card: EPCard {
        var value = EPCard()
        value.title = "想把今天的海寄給你"
        value.message = String(localized: "有些距離，可以用一段聲音拉近。", bundle: EPInterfaceLanguage.bundle)
        value.sender = "小安"; value.recipient = "遠方的你"
        value.place = "海邊"; value.duration = 30
        value.template = template
        value.design = .preset(for: template)
        value.waveform = (0..<40).map { 0.15 + 0.7 * abs(sin(Double($0) * 0.35)) }
        return value
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            EPPostcardFront(card: card, imageURL: nil, compact: true)
            Text(template.title).font(.system(.headline, design: .serif)).foregroundStyle(EPStyle.green)
            Text(template.subtitle).font(.caption).foregroundStyle(EPStyle.muted)
        }
    }
}


private struct EPTemplatePlate: View {
    let group: Int
    private var templates: [EPTemplate] { Array(EPTemplate.allCases.dropFirst(group * 6).prefix(6)) }
    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            Text("EchoPost · Design Studio 3.0").font(.system(.title, design: .serif)).foregroundStyle(EPStyle.green)
            Text(String(localized: "36 款模板 · 第 \(group + 1) 輯", bundle: EPInterfaceLanguage.bundle)).font(.subheadline).foregroundStyle(EPStyle.muted)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], alignment: .leading, spacing: 24) {
                ForEach(templates) { template in EPTemplateShowcase(template: template) }
            }
            Spacer(minLength: 0)
        }
        .padding(28).frame(width: 1000, height: 1150, alignment: .topLeading).background(EPStyle.paper)
    }
}

#Preview("01 · 經典", traits: .fixedLayout(width: 1000, height: 1150)) { EPTemplatePlate(group: 0) }
#Preview("02 · 郵政", traits: .fixedLayout(width: 1000, height: 1150)) { EPTemplatePlate(group: 1) }
#Preview("03 · 日系與古典", traits: .fixedLayout(width: 1000, height: 1150)) { EPTemplatePlate(group: 2) }
#Preview("04 · 平面設計", traits: .fixedLayout(width: 1000, height: 1150)) { EPTemplatePlate(group: 3) }
#Preview("05 · 聲音藝術", traits: .fixedLayout(width: 1000, height: 1150)) { EPTemplatePlate(group: 4) }
#Preview("06 · 攝影", traits: .fixedLayout(width: 1000, height: 1150)) { EPTemplatePlate(group: 5) }

#Preview("聲音卡帶正反面", traits: .fixedLayout(width: 760, height: 800)) {
    let sample: EPCard = {
        var card = EPCard(title: "海風裡的歌", message: "記得那天的海嗎？\n把浪聲留給你。", sender: "小安", recipient: "阿晴", place: "海邊", duration: 25)
        card.applyTemplate(.cassette)
        card.isDemo = true
        card.waveform = (0..<50).map { abs(sin(Double($0) * 0.3)) }
        return card
    }()
    HStack(spacing: 20) {
        ForEach([false, true], id: \.self) { back in
            EPPostcardSides(card: sample, back: back) {
                EPPostcardFront(card: sample, imageURL: nil)
            }.frame(width: 350)
        }
    }
}

struct EPPhotoFrameArt: View {
    let style: EPPhotoFrame

    var body: some View {
        // Draw inside the existing photo bounds without resizing the image or intercepting swipes.
        Group {
            switch style {
            case .plain:
                EmptyView()
            case .white, .black:
                Rectangle().strokeBorder(style == .white ? Color.white : Color.black, lineWidth: 4)
            case .gold:
                Rectangle().strokeBorder(
                    LinearGradient(colors: [Color(epHex: "AE8046"), Color(epHex: "F9E1A0"), Color(epHex: "AB7433")],
                                   startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 4)
            case .doubleLine:
                ZStack {
                    Rectangle().strokeBorder(.white, lineWidth: 2)
                    Rectangle().strokeBorder(.white, lineWidth: 1).padding(5)
                }.shadow(color: .black.opacity(0.45), radius: 1)
            case .dashed:
                Rectangle().strokeBorder(.white, style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [5, 5]))
                    .padding(4).shadow(color: .black.opacity(0.55), radius: 1)
            }
        }.allowsHitTesting(false).accessibilityHidden(true)
    }
}

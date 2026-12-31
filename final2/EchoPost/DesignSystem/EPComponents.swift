import SwiftUI
#if os(iOS)
import UIKit
#else
import AppKit
#endif

enum EPStyle {
    static let paper = Color("EPBackground")
    static let green = Color("EPBrand")
    static let ink = Color("EPInk")
    static let muted = Color("EPMuted")
    static let tan = Color("EPTan")
    static let blue = Color("EPBlue")
    static let card = Color("EPSurface")
    static let rust = Color("EPRust")
    static let line = Color("EPBorder")
}

struct EPPrimaryButton: ButtonStyle {
    @Environment(\.isEnabled) private var enabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var filled = true
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, minHeight: 54)
            .padding(.vertical, 2)
            .padding(.horizontal, 14)
            .foregroundStyle(filled ? EPStyle.paper : EPStyle.green)
            .background(filled ? EPStyle.green : EPStyle.card, in: RoundedRectangle(cornerRadius: EPInterface.Radius.panel))
            .overlay(RoundedRectangle(cornerRadius: EPInterface.Radius.panel).strokeBorder(filled ? .clear : EPStyle.line.opacity(0.85)))
            .opacity(enabled ? (configuration.isPressed ? 0.83 : 1) : 0.62)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.98 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.13), value: configuration.isPressed)
    }
}

struct EPSectionTitle: View {
    let title: String
    var subtitle: String?
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).epInterfaceFont(EPInterface.sectionTitle, size: 20, style: .title3).accessibilityAddTraits(.isHeader)
            if let subtitle { Text(subtitle).font(.caption).foregroundStyle(EPStyle.muted) }
        }
    }
}

struct EPArtwork: View {
    let template: EPTemplate
    var body: some View {
        GeometryReader { geometry in
            Image(EPArtLibrary.image(for: template))
                .resizable()
                .scaledToFill()
                .frame(width: geometry.size.width, height: geometry.size.height)
                .clipped()
                .overlay(template == .film ? Color.black.opacity(0.15) : .clear)
        }
        .accessibilityLabel(String(localized: "內建公有領域畫作背景", bundle: EPInterfaceLanguage.bundle))
    }
}

struct EPExportPhoto {
    let image: Image
    let aspect: CGFloat
}

extension EnvironmentValues {
    @Entry var epExportPhoto: EPExportPhoto? = nil
    @Entry var epHideDesignLayers = false
}

struct EPPhoto: View {
    @Environment(\.epPhotoProbe) private var probe
    let url: URL?
    let template: EPTemplate
    var zoom = 1.0
    var focalX = 0.0
    var focalY = 0.0
    var allowsArtwork = false
    @State private var image: Image?
    @State private var aspect: CGFloat = 1.25
    @Environment(\.epExportPhoto) private var exportPhoto

    var body: some View {
        GeometryReader { geometry in
            let _ = probe.map { $0.frame = geometry.frame(in: .named("EPWebExport")) }
            if let displayed = exportPhoto?.image ?? image {
                let ratio = max(0.01, exportPhoto?.aspect ?? aspect)
                // Fill the current template frame before applying the user's crop.
                let width = max(geometry.size.width, geometry.size.height * ratio) * zoom
                let height = width / ratio
                displayed.resizable().frame(width: width, height: height)
                    .position(x: geometry.size.width / 2 - CGFloat(focalX) * (width - geometry.size.width) / 2,
                              y: geometry.size.height / 2 - CGFloat(focalY) * (height - geometry.size.height) / 2)
            } else {
                EPPhotoPlaceholder()
            }
        }
        .clipped()
        .accessibilityLabel(url == nil && exportPhoto == nil ? String(localized: "照片位置，請加入自己的照片", bundle: EPInterfaceLanguage.bundle) : String(localized: "明信片照片", bundle: EPInterfaceLanguage.bundle))
        .task(id: (url?.path ?? "") + (allowsArtwork ? template.rawValue : "")) {
            image = nil
            guard exportPhoto == nil else { return }
            if let url {
                guard let loaded = await EPMainPhotoCache.load(url), !Task.isCancelled else { return }
                aspect = loaded.aspect; image = loaded.image; return
            }
            #if os(iOS)
            let loaded = url.flatMap { UIImage(contentsOfFile: $0.path) } ?? (allowsArtwork ? UIImage(named: EPArtLibrary.image(for: template)) : nil)
            if let loaded {
                aspect = loaded.size.width / max(1, loaded.size.height)
                image = Image(uiImage: loaded)
            }
            #else
            let loaded = url.flatMap { NSImage(contentsOf: $0) } ?? (allowsArtwork ? NSImage(named: EPArtLibrary.image(for: template)) : nil)
            if let loaded {
                aspect = loaded.size.width / max(1, loaded.size.height)
                image = Image(nsImage: loaded)
            }
            #endif
        }
    }
}

struct EPStamp: View {
    var small = false
    var motif = EPStampMotif.wave
    var tint = EPStyle.green
    var body: some View {
        VStack(spacing: 3) {
            Group {
                if motif.rawValue.hasPrefix("post") {
                    EPStampScene(index: EPStampMotif.allCases.firstIndex(of: motif) ?? 0, tint: tint)
                } else {
                    Image("PostcardCoast").resizable().scaledToFill()
                        .overlay { Image(systemName: motif.symbol).font(.system(size: small ? 8 : 12)).foregroundStyle(.white).shadow(radius: 2) }
                }
            }
            .frame(width: small ? 24 : 38, height: small ? 22 : 33)
            .clipped()
            Text("ECHO POST").font(.system(size: small ? 5 : 7, weight: .semibold, design: .monospaced)).tracking(0.6)
        }
        .padding(small ? 5 : 7)
        .foregroundStyle(tint)
        .background(EPStyle.card)
        .overlay(Rectangle().inset(by: 3).strokeBorder(EPStyle.tan.opacity(0.6), lineWidth: 0.5))
        .mask {
            GeometryReader { geometry in
                Path { path in
                    path.addRect(CGRect(origin: .zero, size: geometry.size))
                    let radius: CGFloat = small ? 1.5 : 2
                    let step: CGFloat = small ? 6 : 8
                    for x in stride(from: CGFloat(0), through: geometry.size.width, by: step) {
                        path.addEllipse(in: CGRect(x: x - radius, y: -radius, width: radius * 2, height: radius * 2))
                        path.addEllipse(in: CGRect(x: x - radius, y: geometry.size.height - radius, width: radius * 2, height: radius * 2))
                    }
                    for y in stride(from: CGFloat(0), through: geometry.size.height, by: step) {
                        path.addEllipse(in: CGRect(x: -radius, y: y - radius, width: radius * 2, height: radius * 2))
                        path.addEllipse(in: CGRect(x: geometry.size.width - radius, y: y - radius, width: radius * 2, height: radius * 2))
                    }
                }.fill(style: FillStyle(eoFill: true))
            }.clipped()
        }
        .rotationEffect(.degrees(7))
        .shadow(color: EPStyle.ink.opacity(0.13), radius: 3, y: 2)
        .accessibilityHidden(true)
    }
}

struct EPWaveform: View {
    var samples: [Double]
    var progress = 0.0
    var color = EPStyle.green
    var body: some View {
        Canvas { context, size in
            let count = max(1, min(70, samples.count))
            let step = size.width / Double(count)
            for index in 0..<count {
                let sample = samples.isEmpty ? 0.04 : samples[index * samples.count / count]
                let height = max(3, size.height * min(1, max(0, sample)))
                let rect = CGRect(x: Double(index) * step, y: (size.height - height) / 2, width: max(1.5, step * 0.42), height: height)
                let tint = Double(index) / Double(count) <= progress ? color : color.opacity(0.30)
                context.fill(Path(roundedRect: rect, cornerRadius: 2), with: .color(tint))
            }
        }
        .frame(height: 42)
        .accessibilityHidden(true)
    }
}

struct EPEnvelope: View {
    let sender: String
    var style = 0
    var postmark = 0
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8).fill([Color(epHex: "E3D3B3"), Color(epHex: "BAC9B8"), Color(epHex: "F6F0E2"), Color(epHex: "C4D7E0"), Color(epHex: "E7C9CB"), Color(epHex: "353F50"), Color(epHex: "F4DDDF"), Color(epHex: "CBD1D1")][min(7, max(0, style))])
            Canvas { context, size in
                var flap = Path()
                flap.move(to: .zero)
                flap.addLine(to: CGPoint(x: size.width / 2, y: size.height * 0.60))
                flap.addLine(to: CGPoint(x: size.width, y: 0))
                context.stroke(flap, with: .color(EPStyle.ink.opacity(0.17)), lineWidth: 1)
                var lower = Path()
                lower.move(to: CGPoint(x: 0, y: size.height))
                lower.addLine(to: CGPoint(x: size.width * 0.35, y: size.height * 0.5))
                lower.move(to: CGPoint(x: size.width, y: size.height))
                lower.addLine(to: CGPoint(x: size.width * 0.65, y: size.height * 0.5))
                context.stroke(lower, with: .color(EPStyle.ink.opacity(0.12)), lineWidth: 1)
            }
            VStack(spacing: 12) {
                Image(systemName: "waveform").font(.title).padding(20)
                    .foregroundStyle(EPStyle.paper).background(EPStyle.green, in: Circle())
                Text(sender.isEmpty ? String(localized: "一封遠方的來信", bundle: EPInterfaceLanguage.bundle) : "From. \(sender)")
                    .font(.system(.headline, design: .serif))
                    .foregroundStyle(style == 5 ? Color(epHex: "F1E8D8") : Color(epHex: "303D35"))
            }
            EPVariantPostmark(kind: postmark).foregroundStyle(style == 5 ? EPStyle.paper : EPStyle.rust.opacity(0.65))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading).padding(22)
            EPAirmailEdge().frame(maxHeight: .infinity, alignment: .bottom).padding(.horizontal, 10).padding(.bottom, 8)
            EPStamp().frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing).padding(20)
        }
        .frame(height: 235)
        .rotationEffect(.degrees(-3))
        .shadow(color: EPStyle.ink.opacity(0.14), radius: 18, y: 10)
        .accessibilityElement(children: .combine)
        .environment(\.colorScheme, .light)
    }
}

struct EPPlayerView: View {
    let card: EPCard
    let store: EPStore
    let audio: EPAudio
    var body: some View {
        VStack(spacing: 14) {
            HStack(spacing: 16) {
                Button {
                    if let url = store.fileURL(card.audioFile) { audio.play(url) }
                } label: {
                    Image(systemName: audio.playing && audio.activeFile == card.audioFile ? "pause.fill" : "play.fill")
                        .font(.title3).frame(width: 54, height: 54)
                        .foregroundStyle(EPStyle.paper).background(EPStyle.green, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(audio.playing && audio.activeFile == card.audioFile ? String(localized: "暫停聲音", bundle: EPInterfaceLanguage.bundle) : String(localized: "播放聲音", bundle: EPInterfaceLanguage.bundle))
                .accessibilityIdentifier("playPostcard")
                .disabled(card.audioFile == nil || audio.recordingBusy || audio.preparingPlayback)
                VStack(alignment: .leading, spacing: 4) {
                    Text(String(localized: "再聽一次，當時的世界。", bundle: EPInterfaceLanguage.bundle)).font(.subheadline)
                    Text(card.soundDescription.isEmpty ? String(localized: "留一點時間給這段聲音。", bundle: EPInterfaceLanguage.bundle) : card.soundDescription)
                        .font(.caption).foregroundStyle(EPStyle.muted)
                }
                Spacer(minLength: 0)
            }
            if card.template == .vinyl || card.template == .frequency || card.design?.studio != nil {
                EPPlaybackArtwork(card: card, imageURL: store.fileURL(card.imageFile), progress: audio.activeFile == card.audioFile ? audio.progress : 0, playing: audio.playing && audio.activeFile == card.audioFile)
            }
            if audio.activeFile == card.audioFile {
                HStack {
                    Text(EPTime.string(card.duration * audio.progress))
                    Spacer()
                    Text(EPTime.string(card.duration))
                }.font(.caption.monospacedDigit())
                Slider(value: Binding(get: { audio.progress }, set: { audio.seek($0) }), in: 0...1)
                    .accessibilityLabel(String(localized: "播放進度", bundle: EPInterfaceLanguage.bundle))
                    .accessibilityValue("\(Int(audio.progress * 100))%")
            }
        }
        .padding(18).background(EPStyle.card, in: RoundedRectangle(cornerRadius: 18))
    }
}

enum EPTime {
    static func string(_ seconds: Double) -> String {
        guard seconds.isFinite else { return "00:00" }
        let value = max(0, Int(seconds))
        return String(format: "%02d:%02d", value / 60, value % 60)
    }
}

extension View {
    func epPanel() -> some View {
        self.padding(18).background(EPStyle.card, in: RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(EPStyle.line.opacity(0.7)))
    }
}

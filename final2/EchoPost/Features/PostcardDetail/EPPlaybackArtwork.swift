import SwiftUI

struct EPPlaybackArtwork: View {
    let card: EPCard
    let imageURL: URL?
    let progress: Double
    let playing: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var body: some View {
        HStack(spacing: 18) {
            if card.template == .vinyl {
                ZStack {
                    Circle().fill(Color(white: 0.12))
                    ForEach(0..<5) { i in Circle().strokeBorder(.white.opacity(0.16), lineWidth: 1).padding(CGFloat(i) * 6 + 5) }
                    EPPhoto(url: imageURL, template: card.template).frame(width: 34, height: 34).clipShape(Circle())
                    Circle().fill(EPStyle.paper).frame(width: 5, height: 5)
                }
                .frame(width: 86, height: 86)
                .rotationEffect(.degrees(reduceMotion ? 0 : progress * card.duration * 36))
                .accessibilityHidden(true)
            } else {
                EPArtWave(samples: card.waveform, style: card.cardDesign.studioOptions.wave, color: EPStyle.green, progress: progress)
                    .frame(height: 65)
            }
            if card.template == .frequency {
                VStack(alignment: .leading, spacing: 7) {
                    Text("ON AIR").font(.caption.monospaced())
                    GeometryReader { geometry in
                        ZStack(alignment: .leading) {
                            Rectangle().fill(EPStyle.line).frame(height: 1)
                            Rectangle().fill(EPStyle.rust).frame(width: 2, height: 18).offset(x: geometry.size.width * progress)
                        }
                    }.frame(height: 20)
                }.frame(maxWidth: .infinity)
            }
            if card.template == .vinyl {
                VStack(alignment: .leading, spacing: 7) {
                    Text(playing ? String(localized: "正在轉動的今天", bundle: EPInterfaceLanguage.bundle) : String(localized: "留一卷，屬於你的聲音", bundle: EPInterfaceLanguage.bundle)).font(.caption)
                    Text("SIDE A · ECHOPOST").font(.system(.caption2, design: .monospaced)).foregroundStyle(EPStyle.muted)
                }
                Spacer(minLength: 0)
            }
        }
    }
}

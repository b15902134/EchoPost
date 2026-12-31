import SwiftUI

/// An original folded letter, with three sound strokes forming a migrating bird.
struct EPPostalEmblem: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        var p = Path()
        p.move(to: CGPoint(x: w * 0.12, y: h * 0.35))
        p.addLine(to: CGPoint(x: w * 0.12, y: h * 0.78))
        p.addQuadCurve(to: CGPoint(x: w * 0.18, y: h * 0.84), control: CGPoint(x: w * 0.12, y: h * 0.84))
        p.addLine(to: CGPoint(x: w * 0.82, y: h * 0.84))
        p.addQuadCurve(to: CGPoint(x: w * 0.88, y: h * 0.78), control: CGPoint(x: w * 0.88, y: h * 0.84))
        p.addLine(to: CGPoint(x: w * 0.88, y: h * 0.35))
        p.move(to: CGPoint(x: w * 0.12, y: h * 0.35))
        p.addLine(to: CGPoint(x: w * 0.5, y: h * 0.62))
        p.addLine(to: CGPoint(x: w * 0.88, y: h * 0.35))
        for (x, top) in [(0.38, 0.25), (0.5, 0.12), (0.62, 0.25)] {
            p.move(to: CGPoint(x: w * x, y: h * top))
            p.addLine(to: CGPoint(x: w * x, y: h * 0.39))
        }
        return p
    }
}

struct EPBrandMark: View {
    var body: some View {
        EPPostalEmblem().stroke(style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round))
            .padding(5).foregroundStyle(EPStyle.green)
            .accessibilityHidden(true)
    }
}

struct EPBrandIllustration: View {
    var chapter = 0
    var body: some View {
        ZStack {
            Circle().fill(EPStyle.tan.opacity(0.13)).padding(15)
            Circle().stroke(EPStyle.line, style: StrokeStyle(lineWidth: 1, dash: [2, 6])).padding(3)
            EPBrandMark().padding(36)
            if chapter == 1 {
                Path { p in
                    p.move(to: CGPoint(x: 35, y: 65))
                    p.addQuadCurve(to: CGPoint(x: 205, y: 50), control: CGPoint(x: 125, y: -10))
                }.stroke(EPStyle.rust, style: StrokeStyle(lineWidth: 1.2, dash: [3, 5]))
            }
            if chapter == 2 {
                Circle().stroke(EPStyle.green, lineWidth: 1).frame(width: 48, height: 48).offset(x: 65, y: 60)
                Text("EP").font(.system(.caption, design: .serif)).foregroundStyle(EPStyle.green).offset(x: 65, y: 60)
            }
        }.frame(width: 240, height: 220).accessibilityHidden(true)
    }
}

struct EPEmptyState: View {
    let title: String
    let message: String
    var body: some View {
        VStack(spacing: 18) {
            EPBrandIllustration()
            Text(title).font(.system(.title3, design: .serif)).multilineTextAlignment(.center)
            Text(message).font(.callout).foregroundStyle(EPStyle.muted).multilineTextAlignment(.center)
        }.padding(24).frame(maxWidth: .infinity)
    }
}

struct EPAppIconArtwork: View {
    var body: some View {
        ZStack {
            Color(epHex: "314D40")
            RoundedRectangle(cornerRadius: 20).stroke(Color(epHex: "CDBB95"), lineWidth: 2).padding(90)
            EPPostalEmblem().stroke(Color(epHex: "F7F3E9"),
                                    style: StrokeStyle(lineWidth: 30, lineCap: .round, lineJoin: .round))
                .padding(205)
        }.frame(width: 1024, height: 1024)
    }
}

#Preview("品牌識別", traits: .fixedLayout(width: 420, height: 520)) {
    VStack(spacing: 24) {
        EPBrandIllustration(chapter: 1)
        Text("EchoPost").font(.system(.largeTitle, design: .serif))
        Text("Send a sound. Keep a moment.").font(.caption).foregroundStyle(EPStyle.muted)
    }.frame(maxWidth: .infinity, maxHeight: .infinity).background(EPStyle.paper).foregroundStyle(EPStyle.ink)
}

import SwiftUI

extension Color {
    init(epHex: String) {
        let number = UInt64(epHex, radix: 16) ?? 0x344F43
        self.init(red: Double((number >> 16) & 255) / 255,
                  green: Double((number >> 8) & 255) / 255, blue: Double(number & 255) / 255)
    }
}

extension EPPalette {
    var swatches: [String] {
        switch self {
        case .kyoto: ["F2EBDD", "C7B49B", "8C9B83", "B66B60", "48473F"]
        case .parisBook: ["F6EFE3", "D5BFA6", "8D645C", "485B50", "302C2A"]
        case .seaside: ["F3EAD7", "D2B995", "8FB0B7", "537B8D", "344E5B"]
        case .nightRadio: ["171D29", "30394B", "A6B2C5", "C6A36B", "E9DFCD"]
        case .showa: ["F0DEB9", "D3A344", "B94D43", "496F69", "463D35"]
        case .frenchGarden: ["F7F0E8", "D9C0C4", "B3BDA3", "8B9C89", "66564E"]
        case .autumn: ["F3E6D0", "D2AD80", "B9794F", "8C624B", "514339"]
        case .iceland: ["EDF0EE", "C1D2D5", "8D9EAA", "586F7C", "343F49"]
        case .artGallery: ["FAF8F3", "DDD8CF", "A6A298", "686861", "292A27"]
        case .sunset: ["F6D7AC", "DFA17C", "B96E6D", "73596E", "3C3C55"]
        case .forestPost: ["F5F1E5", "D4D8C2", "A0B197", "637B70", "344F43"]
        case .risoInk: ["F8F0DA", "F2B84B", "E36C77", "466DA5", "263B62"]
        case .cherry: ["FFF1F0", "F0CFD1", "DDA2AC", "9E576B", "5C3444"]
        case .cobalt: ["F6F3E8", "E0C88D", "7D9BBB", "385A9B", "213657"]
        case .terracotta: ["F8ECDD", "E4C1A3", "CE8B6E", "9D604B", "573D34"]
        case .lemon: ["FFF9DE", "F3DC76", "B6C19B", "6F8B70", "354C3E"]
        case .plum: ["F7EDF2", "DCC1D8", "B68BAE", "825C83", "49384D"]
        case .sand: ["F4EFE5", "D8CBB7", "B4AC98", "817C6D", "494A40"]
        case .forest: ["F7F5ED","D6DDCE","A0B197","637B70","365D49"]
        case .ocean: ["F0F5F5","C9D8DA","8FB0B7","537B8D","33647D"]
        case .rose: ["FCF2F1","E3C9CC","C998A4","AA6C7C","8D4754"]
        case .ochre: ["FAF3E4","DEC7A4","BEA077","A37D45","7D592E"]
        case .lavender: ["F6F1FA","D9CBDF","B8A3CB","977AAA","665187"]
        case .charcoal: ["F7F6F0","D8D8D0","A5AAA7","6A7472","30383B"]
        }
    }
    var secondaryInk: Color { Color(epHex: swatches[3]) }
    var printColor: Color { Color(epHex: swatches[2]) }
}

enum EPArtCatalog {
    static var papers: [String] { [String(localized: "平滑信紙", bundle: EPInterfaceLanguage.bundle),String(localized: "古典信箋", bundle: EPInterfaceLanguage.bundle),String(localized: "日式和紙", bundle: EPInterfaceLanguage.bundle),String(localized: "手工棉紙", bundle: EPInterfaceLanguage.bundle),String(localized: "復古牛皮", bundle: EPInterfaceLanguage.bundle),String(localized: "水彩紙", bundle: EPInterfaceLanguage.bundle),String(localized: "亞麻纖維", bundle: EPInterfaceLanguage.bundle),String(localized: "點格手帳", bundle: EPInterfaceLanguage.bundle),String(localized: "孔版油墨", bundle: EPInterfaceLanguage.bundle),String(localized: "細沙紙", bundle: EPInterfaceLanguage.bundle),String(localized: "浮雕格紋", bundle: EPInterfaceLanguage.bundle),String(localized: "新聞紙", bundle: EPInterfaceLanguage.bundle)] }
    static var borders: [String] { [String(localized: "無框", bundle: EPInterfaceLanguage.bundle),String(localized: "細線", bundle: EPInterfaceLanguage.bundle),String(localized: "雙線", bundle: EPInterfaceLanguage.bundle),String(localized: "撕紙", bundle: EPInterfaceLanguage.bundle),String(localized: "郵票齒孔", bundle: EPInterfaceLanguage.bundle),String(localized: "底片", bundle: EPInterfaceLanguage.bundle),String(localized: "植物曲線", bundle: EPInterfaceLanguage.bundle),String(localized: "金色幾何", bundle: EPInterfaceLanguage.bundle),String(localized: "圓角", bundle: EPInterfaceLanguage.bundle),String(localized: "拱窗", bundle: EPInterfaceLanguage.bundle),String(localized: "角落標記", bundle: EPInterfaceLanguage.bundle),String(localized: "縫線", bundle: EPInterfaceLanguage.bundle),String(localized: "波浪", bundle: EPInterfaceLanguage.bundle),String(localized: "厚紙框", bundle: EPInterfaceLanguage.bundle),String(localized: "打字虛線", bundle: EPInterfaceLanguage.bundle)] }
    static var envelopes: [String] { [String(localized: "經典牛皮", bundle: EPInterfaceLanguage.bundle),String(localized: "森林綠", bundle: EPInterfaceLanguage.bundle),String(localized: "奶油白", bundle: EPInterfaceLanguage.bundle),String(localized: "航空藍", bundle: EPInterfaceLanguage.bundle),String(localized: "玫瑰信箋", bundle: EPInterfaceLanguage.bundle),String(localized: "夜色信封", bundle: EPInterfaceLanguage.bundle),String(localized: "櫻花粉", bundle: EPInterfaceLanguage.bundle),String(localized: "灰藍書信", bundle: EPInterfaceLanguage.bundle)] }
    static var postmarks: [String] { [String(localized: "圓形日戳", bundle: EPInterfaceLanguage.bundle),String(localized: "雙圈郵戳", bundle: EPInterfaceLanguage.bundle),String(localized: "方形信章", bundle: EPInterfaceLanguage.bundle),String(localized: "火漆印記", bundle: EPInterfaceLanguage.bundle),String(localized: "航空線戳", bundle: EPInterfaceLanguage.bundle),String(localized: "旅行紀念", bundle: EPInterfaceLanguage.bundle),String(localized: "星光印章", bundle: EPInterfaceLanguage.bundle),String(localized: "植物信章", bundle: EPInterfaceLanguage.bundle),String(localized: "日式朱印", bundle: EPInterfaceLanguage.bundle),String(localized: "日期標籤", bundle: EPInterfaceLanguage.bundle),String(localized: "聲音檔案", bundle: EPInterfaceLanguage.bundle),String(localized: "手寫寄語", bundle: EPInterfaceLanguage.bundle)] }
}

struct EPPaperTexture: View {
    let kind: Int
    var intensity = 0.08
    var color = EPStyle.ink

    var body: some View {
        Canvas { context, size in
            guard kind > 0, intensity > 0, size.width > 0, size.height > 0 else { return }
            let strength = min(1, intensity / 0.2)
            let tint = [4: "BA7335", 5: "609DA6", 11: "AB936D"][kind]
            if let tint {
                context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(epHex: tint).opacity(strength * 0.38)))
            }
            var marks = Path()
            if [1, 6, 7, 8, 10, 11].contains(kind) {
                let step: CGFloat = [1: 24, 6: 5, 7: 13, 8: 6, 10: 18, 11: 9][kind] ?? 12
                for y in stride(from: step / 2, to: size.height, by: step) {
                    if kind == 7 || kind == 8 {
                        let radius: CGFloat = kind == 7 ? 1.35 : 0.95
                        for x in stride(from: step / 2, to: size.width, by: step) {
                            marks.addEllipse(in: CGRect(x: x, y: y, width: radius * 2, height: radius * 2))
                        }
                    } else {
                        marks.move(to: CGPoint(x: 0, y: y))
                        marks.addLine(to: CGPoint(x: size.width, y: y))
                    }
                }
                if kind == 6 || kind == 10 {
                    for x in stride(from: step / 2, to: size.width, by: step) {
                        marks.move(to: CGPoint(x: x, y: 0))
                        marks.addLine(to: CGPoint(x: x, y: size.height))
                    }
                }
                if kind == 7 || kind == 8 {
                    context.fill(marks, with: .color(color.opacity(strength * 0.7)))
                } else {
                    context.stroke(marks, with: .color(color.opacity(strength * 0.42)), lineWidth: kind == 6 ? 0.65 : 1)
                }
            }
            // Keep fibers stationary when the card redraws during editing.
            var seed = UInt64(kind)
            func fraction() -> CGFloat {
                seed = seed &* 6364136223846793005 &+ 1
                return CGFloat(seed >> 40) / 16777216
            }
            let density: CGFloat = kind == 9 ? 35 : kind == 5 ? 480 : 145
            let count = Int(min(9000, size.width * size.height / density))
            var fibers = Path()
            for _ in 0..<count {
                let x = fraction() * size.width
                let y = fraction() * size.height
                if kind == 2 || kind == 4 {
                    fibers.move(to: CGPoint(x: x, y: y))
                    fibers.addLine(to: CGPoint(x: x + 3 + fraction() * 11, y: y + fraction() * 8 - 4))
                } else {
                    let length = (kind == 5 ? 18 : kind == 3 ? 5 : 2) * (0.3 + fraction())
                    fibers.addEllipse(in: CGRect(x: x, y: y, width: length, height: length * 0.78))
                }
            }
            if kind == 2 || kind == 4 {
                context.stroke(fibers, with: .color(color.opacity(strength * 0.48)), lineWidth: 0.9)
            } else {
                context.fill(fibers, with: .color(color.opacity(strength * (kind == 5 ? 0.12 : 0.38))))
            }
        }.allowsHitTesting(false).accessibilityHidden(true)
    }
}

struct EPArtWave: View {
    var weight = 1.0
    let samples: [Double]
    var style = EPWaveStyle.bars
    var color = EPStyle.green
    var progress = 0.0

    var body: some View {
        Canvas { context, size in
            let count = min(80, max(1, samples.count))
            let values = (0..<count).map { i in samples.isEmpty ? 0.02 : min(1, max(0, samples[i * samples.count / count])) }
            let step = size.width / Double(count)
            switch style {
            case .bars, .dots, .score:
                if style == .score {
                    for line in 1...5 {
                        let y = size.height * Double(line) / 6
                        var p = Path(); p.move(to: CGPoint(x: 0, y: y)); p.addLine(to: CGPoint(x: size.width, y: y))
                        context.stroke(p, with: .color(color.opacity(0.2)), lineWidth: 0.6)
                    }
                }
                for i in 0..<count {
                    let h = max(2, values[i] * size.height * 0.85)
                    let x = Double(i) * step
                    let rect = style == .dots || style == .score
                        ? CGRect(x: x, y: (1 - values[i]) * max(0, size.height - 5), width: max(2, step * 0.55 * weight), height: max(2, step * 0.55 * weight))
                        : CGRect(x: x, y: (size.height - h) / 2, width: max(1.5, step * 0.42 * weight), height: h)
                    let p = style == .bars ? Path(roundedRect: rect, cornerRadius: 2) : Path(ellipseIn: rect)
                    context.fill(p, with: .color(color.opacity(Double(i) / Double(count) <= progress ? 1 : 0.65)))
                }
            case .line, .mountains, .mirror:
                var p = Path()
                for i in 0..<count {
                    let point = CGPoint(x: Double(i) * step, y: size.height * (0.85 - values[i] * 0.7))
                    if i == 0 { p.move(to: point) } else { p.addLine(to: point) }
                }
                if style == .mountains {
                    p.addLine(to: CGPoint(x: size.width, y: size.height)); p.addLine(to: CGPoint(x: 0, y: size.height)); p.closeSubpath()
                    context.fill(p, with: .color(color.opacity(0.35)))
                } else {
                    context.stroke(p, with: .color(color), style: StrokeStyle(lineWidth: 1.6 * weight, lineCap: .round, lineJoin: .round))
                    if style == .mirror {
                        var lower = context
                        lower.translateBy(x: 0, y: size.height); lower.scaleBy(x: 1, y: -1)
                        lower.stroke(p, with: .color(color.opacity(0.35)), lineWidth: 1)
                    }
                }
            case .stars:
                guard !samples.isEmpty else { return }
                for i in values.indices {
                    let value = values[i]
                    let y = (value * 17 + values[(i + 7) % count] * 11).truncatingRemainder(dividingBy: 1)
                    let r = (0.6 + value * 2) * weight
                    let dot = CGRect(x: (Double(i) + 0.5) * step - r, y: y * max(0, size.height - 2*r), width: 2*r, height: 2*r)
                    context.fill(Path(ellipseIn: dot), with: .color(color.opacity(0.4 + value * 0.6)))
                }
            case .fingerprint, .vinyl, .halo:
                guard !samples.isEmpty else { return }
                let radius = min(size.width, size.height) * 0.46
                let rings = style == .vinyl ? 12 : 7
                for band in 0..<rings {
                    var line = Path()
                    for i in values.indices {
                        let angle = Double(i) * 2 * Double.pi / Double(count)
                        let value = values[(i + band * 3) % count]
                        let fraction = Double(band + 1) / Double(rings)
                        let extent = style == .vinyl ? 0.06 : 0.24
                        let r = radius * (fraction * (1 - extent) + extent * value)
                        let x = cos(angle) * r * (style == .fingerprint ? 0.76 : 1)
                        let y = sin(angle) * r
                        let point = CGPoint(x: size.width / 2 + x, y: size.height / 2 + y)
                        if i == 0 { line.move(to: point) } else { line.addLine(to: point) }
                    }
                    if style != .fingerprint { line.closeSubpath() }
                    let alpha = style == .halo ? 0.12 + Double(band + 1) / Double(rings) * 0.55 : 0.82
                    context.stroke(line, with: .color(color.opacity(alpha)), lineWidth: max(0.45, radius / 40) * weight)
                }
            case .ring, .orbit:
                let center = CGPoint(x: size.width / 2, y: size.height / 2)
                let radius = min(size.width, size.height) * 0.27
                for i in 0..<count {
                    let angle = Double(i) / Double(count) * .pi * 2
                    let extra = values[i] * min(size.width, size.height) * 0.19
                    var p = Path()
                    p.move(to: CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius))
                    p.addLine(to: CGPoint(x: center.x + cos(angle) * (radius + extra), y: center.y + sin(angle) * (radius + extra)))
                    context.stroke(p, with: .color(color), style: StrokeStyle(lineWidth: (style == .orbit ? 1 : 2) * weight, lineCap: .round))
                    if style == .orbit {
                        let r = CGRect(x: center.x + cos(angle) * (radius + extra) - 1.5, y: center.y + sin(angle) * (radius + extra) - 1.5, width: 3, height: 3)
                        context.fill(Path(ellipseIn: r), with: .color(color.opacity(0.6)))
                    }
                }
            }
        }.accessibilityHidden(true)
    }
}

struct EPBorderArt: View {
    let kind: Int
    var color = EPStyle.green
    var body: some View {
        GeometryReader { geometry in
            let rect = CGRect(origin: .zero, size: geometry.size).insetBy(dx: 8, dy: 8)
            ZStack {
                if kind > 0 {
                    Path { path in
                        if kind == 3 || kind == 12 {
                            path.move(to: rect.origin)
                            for i in 0...80 {
                                let x = rect.minX + rect.width * Double(i) / 80
                                path.addLine(to: CGPoint(x: x, y: rect.minY + sin(Double(i) * 2.1) * (kind == 3 ? 2.5 : 1.3)))
                            }
                            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
                            for i in 0...80 {
                                let x = rect.maxX - rect.width * Double(i) / 80
                                path.addLine(to: CGPoint(x: x, y: rect.maxY + sin(Double(i) * 2.1) * 2))
                            }
                            path.closeSubpath()
                        } else if kind == 9 {
                            path.addRoundedRect(in: rect, cornerSize: CGSize(width: rect.width / 2, height: 35))
                        } else {
                            path.addRoundedRect(in: rect, cornerSize: CGSize(width: kind == 8 ? 18 : 2, height: kind == 8 ? 18 : 2))
                            if [2, 6, 7, 13].contains(kind) { path.addRect(rect.insetBy(dx: 5, dy: 5)) }
                        }
                    }
                    .stroke(color.opacity(0.65), style: StrokeStyle(lineWidth: kind == 13 ? 5 : 1, dash: kind == 4 ? [1,5] : kind == 5 ? [8,4] : kind == 11 ? [5,2,1,2] : kind == 14 ? [2,3] : []))
                    if kind == 6 || kind == 7 || kind == 10 {
                        VStack { HStack { EPVectorRosette(seed: kind); Spacer(); EPVectorRosette(seed: kind + 1) }; Spacer(); HStack { EPVectorRosette(seed: kind + 2); Spacer(); EPVectorRosette(seed: kind + 3) } }
                            .foregroundStyle(color).padding(9)
                    }
                }
            }
        }.allowsHitTesting(false).accessibilityHidden(true)
    }
}

struct EPVectorRosette: View {
    var seed = 0
    var body: some View {
        Canvas { context, size in
            let petals = seed % 5 + 4
            for i in 0..<petals {
                let angle = Double(i) * .pi * 2 / Double(petals)
                let x = size.width / 2 + cos(angle) * 5
                let y = size.height / 2 + sin(angle) * 5
                context.fill(Path(ellipseIn: CGRect(x: x - 2, y: y - 2, width: 4, height: 4)), with: .foreground)
            }
        }.frame(width: 18, height: 18)
    }
}

struct EPStampScene: View {
    let index: Int
    var tint = EPStyle.green
    var body: some View {
        Canvas { context, size in
            let group = index % 6
            let variation = Double(index / 6 + 1)
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(tint.opacity(0.12)))
            if group == 0 || group == 1 {
                let sun = CGRect(x: size.width * 0.62, y: size.height * 0.15, width: 8, height: 8)
                context.fill(Path(ellipseIn: sun), with: .color(tint.opacity(0.8)))
                var p = Path(); p.move(to: CGPoint(x: 0, y: size.height))
                for i in 0...30 {
                    let x = size.width * Double(i) / 30
                    let y = size.height * (0.62 + sin(Double(i) * 0.2 + variation) * 0.13)
                    p.addLine(to: CGPoint(x: x, y: y))
                }
                p.addLine(to: CGPoint(x: size.width, y: size.height)); p.closeSubpath()
                context.fill(p, with: .color(tint.opacity(group == 0 ? 0.6 : 0.3)))
            } else if group == 2 {
                for i in 0..<5 {
                    let h = size.height * (0.25 + Double((i + index) % 4) * 0.12)
                    context.fill(Path(CGRect(x: Double(i) * size.width / 5 + 2, y: size.height - h, width: size.width / 5 - 4, height: h)), with: .color(tint.opacity(0.6)))
                }
            } else {
                let petals = 4 + index % 5
                for i in 0..<petals {
                    let a = Double(i) * .pi * 2 / Double(petals)
                    let r = min(size.width, size.height) * 0.23
                    let rect = CGRect(x: size.width / 2 + cos(a) * r - 4, y: size.height / 2 + sin(a) * r - 6, width: 8, height: 12)
                    context.fill(group == 3 ? Path(ellipseIn: rect) : Path(roundedRect: rect, cornerRadius: group == 4 ? 1 : 4), with: .color(tint.opacity(0.65)))
                }
            }
        }.accessibilityHidden(true)
    }
}

#Preview("紙張材質") {
    LazyVGrid(columns: [GridItem(.fixed(160)), GridItem(.fixed(160))], spacing: 12) {
        ForEach(Array(EPArtCatalog.papers.enumerated()), id: \.element) { index, name in
            VStack {
                EPStyle.paper.overlay {
                    EPPaperTexture(kind: index, intensity: 0.12, color: EPStyle.green)
                }.frame(height: 90)
                Text(name).font(.caption)
            }
        }
    }.frame(width: 350)
}

import SwiftUI
#if os(iOS)
import UIKit
#else
import AppKit
#endif

enum EPArtColor {
    static func hex(_ color: Color) -> String {
        #if os(iOS)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        guard UIColor(color).getRed(&r, green: &g, blue: &b, alpha: &a) else { return "314D40" }
        #else
        guard let source = NSColor(color).usingColorSpace(.deviceRGB) else { return "314D40" }
        let r = source.redComponent, g = source.greenComponent, b = source.blueComponent
        #endif
        return String(format: "%02X%02X%02X", Int(min(1,max(0,r))*255), Int(min(1,max(0,g))*255), Int(min(1,max(0,b))*255))
    }
}

struct EPVectorElement: Shape {
    let kind: Int
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let r = rect.insetBy(dx: 2, dy: 2)
        switch kind {
        case 0: return Path(ellipseIn: r)
        case 1: return Path(r)
        case 2: return Path(roundedRect: r, cornerRadius: min(r.width, r.height) * 0.18)
        case 3: return Path(roundedRect: r, cornerRadius: min(r.width, r.height) / 2)
        case 4:
            path.move(to: CGPoint(x:r.midX,y:r.minY))
            path.addLine(to:CGPoint(x:r.maxX,y:r.maxY)); path.addLine(to:CGPoint(x:r.minX,y:r.maxY)); path.closeSubpath()
        case 5:
            for i in 0..<4 {
                let angle = Double(i) * .pi / 2 - .pi / 2
                let point = CGPoint(x:r.midX+cos(angle)*r.width/2,y:r.midY+sin(angle)*r.height/2)
                if i == 0 { path.move(to:point) } else { path.addLine(to:point) }
            }
            path.closeSubpath()
        case 6, 7:
            let points = kind == 6 ? 5 : 12
            for i in 0..<(points*2) {
                let angle = Double(i) * .pi / Double(points) - .pi / 2
                let ratio = i.isMultiple(of:2) ? 1.0 : (kind == 6 ? 0.43 : 0.78)
                let point = CGPoint(x:r.midX+cos(angle)*r.width/2*ratio,y:r.midY+sin(angle)*r.height/2*ratio)
                if i == 0 { path.move(to:point) } else { path.addLine(to:point) }
            }
            path.closeSubpath()
        case 8:
            path.move(to:CGPoint(x:r.midX,y:r.maxY))
            path.addCurve(to:CGPoint(x:r.midX,y:r.minY+r.height*0.25),control1:CGPoint(x:r.minX-r.width*0.3,y:r.midY),control2:CGPoint(x:r.minX,y:r.minY-r.height*0.3))
            path.addCurve(to:CGPoint(x:r.midX,y:r.maxY),control1:CGPoint(x:r.maxX,y:r.minY-r.height*0.3),control2:CGPoint(x:r.maxX+r.width*0.3,y:r.midY))
        case 9:
            path.addEllipse(in:r)
            path.addEllipse(in:r.insetBy(dx:r.width*0.2,dy:r.height*0.2))
        case 10:
            path.move(to:CGPoint(x:r.minX,y:r.minY))
            path.addLine(to:CGPoint(x:r.maxX,y:r.minY))
            path.addLine(to:CGPoint(x:r.maxX-r.width*0.15,y:r.midY))
            path.addLine(to:CGPoint(x:r.maxX,y:r.maxY))
            path.addLine(to:CGPoint(x:r.minX,y:r.maxY))
            path.addLine(to:CGPoint(x:r.minX+r.width*0.15,y:r.midY)); path.closeSubpath()
        default:
            path.addRoundedRect(in:CGRect(x:r.minX,y:r.midY-r.height*0.06,width:r.width,height:r.height*0.12),cornerSize:CGSize(width:3,height:3))
        }
        return path
    }
    static var names: [String] { [String(localized: "圓形", bundle: EPInterfaceLanguage.bundle),String(localized: "方形", bundle: EPInterfaceLanguage.bundle),String(localized: "圓角方形", bundle: EPInterfaceLanguage.bundle),String(localized: "膠囊", bundle: EPInterfaceLanguage.bundle),String(localized: "三角形", bundle: EPInterfaceLanguage.bundle),String(localized: "菱形", bundle: EPInterfaceLanguage.bundle),String(localized: "星星", bundle: EPInterfaceLanguage.bundle),String(localized: "放射形", bundle: EPInterfaceLanguage.bundle),String(localized: "愛心", bundle: EPInterfaceLanguage.bundle),String(localized: "圓環", bundle: EPInterfaceLanguage.bundle),String(localized: "緞帶", bundle: EPInterfaceLanguage.bundle),String(localized: "分隔線", bundle: EPInterfaceLanguage.bundle)] }
}

extension EPCardSticker {
    var editorCategory: String {
        let number = Int(rawValue.replacingOccurrences(of:"mark",with:"")) ?? 0
        switch number {
        case 1...20: return EPInterfaceLabel.title("自然")
        case 21...36: return EPInterfaceLabel.title("旅行")
        case 37...43: return EPInterfaceLabel.title("手帳")
        case 44...49: return EPInterfaceLabel.title("心意")
        case 50...54: return EPInterfaceLabel.title("日常")
        case 55...64: return EPInterfaceLabel.title("動物")
        case 65...74: return EPInterfaceLabel.title("聲音")
        default:
            return self == .airplane ? "旅行" : self == .music ? "聲音" : self == .heart ? "心意" : "自然"
        }
    }
    var editorName: String {
        let names = ["sun.max":String(localized: "太陽", bundle: EPInterfaceLanguage.bundle),"cloud":String(localized: "雲朵", bundle: EPInterfaceLanguage.bundle),"cloud.rain":String(localized: "下雨", bundle: EPInterfaceLanguage.bundle),"snowflake":String(localized: "雪花", bundle: EPInterfaceLanguage.bundle),"wind":String(localized: "風", bundle: EPInterfaceLanguage.bundle),
                     "flame":String(localized: "火光", bundle: EPInterfaceLanguage.bundle),"drop":String(localized: "水滴", bundle: EPInterfaceLanguage.bundle),"moon":String(localized: "月亮", bundle: EPInterfaceLanguage.bundle),"star":String(localized: "星星", bundle: EPInterfaceLanguage.bundle),"sparkles":String(localized: "閃光", bundle: EPInterfaceLanguage.bundle),
                     "rainbow":String(localized: "彩虹", bundle: EPInterfaceLanguage.bundle),"cloud.sun":String(localized: "晴天", bundle: EPInterfaceLanguage.bundle),"mountain.2":String(localized: "山峰", bundle: EPInterfaceLanguage.bundle),"tree":String(localized: "樹木", bundle: EPInterfaceLanguage.bundle),"leaf":String(localized: "葉子", bundle: EPInterfaceLanguage.bundle),
                     "camera.macro":String(localized: "花朵", bundle: EPInterfaceLanguage.bundle),"carrot":String(localized: "蔬果", bundle: EPInterfaceLanguage.bundle),"water.waves":String(localized: "海浪", bundle: EPInterfaceLanguage.bundle),"sailboat":String(localized: "帆船", bundle: EPInterfaceLanguage.bundle),
                     "ferry":String(localized: "渡輪", bundle: EPInterfaceLanguage.bundle),"airplane":String(localized: "飛機", bundle: EPInterfaceLanguage.bundle),"tram":String(localized: "電車", bundle: EPInterfaceLanguage.bundle),"train.side.front.car":String(localized: "火車", bundle: EPInterfaceLanguage.bundle),"bicycle":String(localized: "單車", bundle: EPInterfaceLanguage.bundle),
                     "car":String(localized: "汽車", bundle: EPInterfaceLanguage.bundle),"bus":String(localized: "公車", bundle: EPInterfaceLanguage.bundle),"backpack":String(localized: "背包", bundle: EPInterfaceLanguage.bundle),"map":String(localized: "地圖", bundle: EPInterfaceLanguage.bundle),"globe":String(localized: "世界", bundle: EPInterfaceLanguage.bundle),"binoculars":String(localized: "探索", bundle: EPInterfaceLanguage.bundle),
                     "tent":String(localized: "露營", bundle: EPInterfaceLanguage.bundle),"camera":String(localized: "相機", bundle: EPInterfaceLanguage.bundle),"photo":String(localized: "照片", bundle: EPInterfaceLanguage.bundle),"book":String(localized: "書本", bundle: EPInterfaceLanguage.bundle),"pencil":String(localized: "鉛筆", bundle: EPInterfaceLanguage.bundle),"paperclip":String(localized: "迴紋針", bundle: EPInterfaceLanguage.bundle),
                     "scissors":String(localized: "剪刀", bundle: EPInterfaceLanguage.bundle),"envelope":String(localized: "信封", bundle: EPInterfaceLanguage.bundle),"envelope.open":String(localized: "來信", bundle: EPInterfaceLanguage.bundle),"paperplane":String(localized: "紙飛機", bundle: EPInterfaceLanguage.bundle),"heart":String(localized: "愛心", bundle: EPInterfaceLanguage.bundle),
                     "heart.circle":String(localized: "陪伴", bundle: EPInterfaceLanguage.bundle),"hands.clap":String(localized: "鼓掌", bundle: EPInterfaceLanguage.bundle),"gift":String(localized: "禮物", bundle: EPInterfaceLanguage.bundle),"birthday.cake":String(localized: "生日", bundle: EPInterfaceLanguage.bundle),"balloon":String(localized: "氣球", bundle: EPInterfaceLanguage.bundle),
                     "cup.and.saucer":String(localized: "咖啡", bundle: EPInterfaceLanguage.bundle),"fork.knife":String(localized: "餐桌", bundle: EPInterfaceLanguage.bundle),"wineglass":String(localized: "微醺", bundle: EPInterfaceLanguage.bundle),"mug":String(localized: "熱茶", bundle: EPInterfaceLanguage.bundle),
                     "takeoutbag.and.cup.and.straw":String(localized: "野餐", bundle: EPInterfaceLanguage.bundle),"cat":String(localized: "貓咪", bundle: EPInterfaceLanguage.bundle),"dog":String(localized: "狗狗", bundle: EPInterfaceLanguage.bundle),"bird":String(localized: "小鳥", bundle: EPInterfaceLanguage.bundle),"fish":String(localized: "魚", bundle: EPInterfaceLanguage.bundle),
                     "pawprint":String(localized: "腳印", bundle: EPInterfaceLanguage.bundle),"tortoise":String(localized: "烏龜", bundle: EPInterfaceLanguage.bundle),"hare":String(localized: "兔子", bundle: EPInterfaceLanguage.bundle),"leaf.circle":String(localized: "自然印記", bundle: EPInterfaceLanguage.bundle),"ladybug":String(localized: "瓢蟲", bundle: EPInterfaceLanguage.bundle),
                     "ant":String(localized: "螞蟻", bundle: EPInterfaceLanguage.bundle),"headphones":String(localized: "耳機", bundle: EPInterfaceLanguage.bundle),"music.note":String(localized: "音符", bundle: EPInterfaceLanguage.bundle),"radio":String(localized: "電台", bundle: EPInterfaceLanguage.bundle),"opticaldisc":String(localized: "唱片", bundle: EPInterfaceLanguage.bundle),
                     "pianokeys":String(localized: "鋼琴", bundle: EPInterfaceLanguage.bundle),"guitars":String(localized: "吉他", bundle: EPInterfaceLanguage.bundle),"mic":String(localized: "麥克風", bundle: EPInterfaceLanguage.bundle),"waveform":String(localized: "音波", bundle: EPInterfaceLanguage.bundle),"record.circle":String(localized: "錄音", bundle: EPInterfaceLanguage.bundle),"sparkle":String(localized: "微光", bundle: EPInterfaceLanguage.bundle)]
        return names[symbol] ?? title
    }
}

struct EPBackgroundLibrary: View {
    @Binding var design: EPCardDesign
    private let colors = [
        ["F2EBDD","C7B49B"],["F3EAD7","8FB0B7"],["F7F0E8","D9C0C4"],["EDF0EE","8D9EAA"],
        ["F6D7AC","B96E6D"],["F5F1E5","A0B197"],["F8F0DA","E36C77"],["DDD8CF","686861"],
        ["E8E0F0","9583B0"],["F4E3C1","D19A53"],["D9E6EE","466DA5"],["F3D8D2","B66B60"]
    ]
    var body: some View {
        VStack(alignment:.leading,spacing:18) {
            Text(String(localized: "漸層色罩", bundle: EPInterfaceLanguage.bundle)).font(.headline)
            LazyVGrid(columns:[GridItem(.adaptive(minimum:90))],spacing:12) {
                ForEach(colors,id:\.self) { pair in
                    Button {
                        var options = design.studioOptions
                        options.gradientA = pair[0]; options.gradientB = pair[1]
                        options.gradientC = nil; options.gradientAngle = 45
                        design.studio = options
                    } label: {
                        LinearGradient(colors:pair.map { Color(epHex:$0) },startPoint:.topLeading,endPoint:.bottomTrailing)
                            .frame(height:64).clipShape(RoundedRectangle(cornerRadius:10))
                            .overlay(alignment:.bottomTrailing) {
                                if design.studioOptions.gradientA == pair[0] {
                                    Image(systemName:"checkmark.circle.fill").padding(6)
                                }
                            }
                    }.buttonStyle(.plain).accessibilityLabel(String(localized: "漸層 \(pair[0]) 至 \(pair[1])", bundle: EPInterfaceLanguage.bundle))
                }
            }
            Button(String(localized: "移除色罩", bundle: EPInterfaceLanguage.bundle),systemImage:"xmark.circle") {
                var options = design.studioOptions
                options.gradientA = nil; options.gradientB = nil; options.gradientC = nil
                design.studio = options
            }.buttonStyle(.bordered)
            EPPaperPicker(design: $design)
            Text(String(localized: "色罩會淡淡疊在作品上，紙張保留模板的構圖。", bundle: EPInterfaceLanguage.bundle)).font(.caption).foregroundStyle(EPStyle.muted)
            EPGradientControls(design:$design)
        }
    }
}

extension EPDesignLayer {
    var editorTitle: String {
        if kind == .text { return String(text.prefix(22)) }
        if kind == .photo { return String(localized: "拼貼照片", bundle: EPInterfaceLanguage.bundle) }
        if let shape, EPVectorElement.names.indices.contains(shape) { return EPVectorElement.names[shape] }
        return sticker.editorName
    }
}

struct EPLayerStyleControls: View {
    @Binding var layer: EPDesignLayer
    private func color(_ key: WritableKeyPath<EPDesignLayer,String?>, fallback: String) -> Binding<Color> {
        Binding(get:{ Color(epHex:layer[keyPath:key] ?? fallback) },set:{ layer[keyPath:key] = EPArtColor.hex($0) })
    }
    var body: some View {
        VStack(alignment:.leading,spacing:14) {
            if layer.kind == .text {
                HStack {
                    Text(String(localized: "字級", bundle: EPInterfaceLanguage.bundle))
                    Slider(value:Binding(get:{layer.fontSize ?? 18},set:{layer.fontSize=$0}),in:8...96,step:1)
                        .accessibilityLabel(String(localized: "文字字級", bundle: EPInterfaceLanguage.bundle))
                    Text("\(Int(layer.fontSize ?? 18))").monospacedDigit().frame(minWidth:30)
                }
                Toggle(epText("文字描邊", "Text outline"), isOn: Binding(get: { layer.outline != nil }, set: { layer.outline = $0 ? "FFFFFF" : nil }))
                if layer.outline != nil {
                    EPInlineColorPicker(title: epText("描邊顏色", "Outline color"), selection: color(\.outline, fallback: "FFFFFF"))
                }
                Toggle(String(localized: "粗體", bundle: EPInterfaceLanguage.bundle),isOn:Binding(get:{layer.bold ?? false},set:{layer.bold=$0}))
                Picker(String(localized: "文字對齊", bundle: EPInterfaceLanguage.bundle),selection:Binding(get:{layer.textAlign ?? 0},set:{layer.textAlign=$0})) {
                    Text(String(localized: "靠左", bundle: EPInterfaceLanguage.bundle)).tag(0); Text(String(localized: "置中", bundle: EPInterfaceLanguage.bundle)).tag(1); Text(String(localized: "靠右", bundle: EPInterfaceLanguage.bundle)).tag(2)
                }.pickerStyle(.segmented)
            }
            EPInlineColorPicker(title: String(localized: "文字／素材顏色", bundle: EPInterfaceLanguage.bundle),selection:color(\.ink,fallback:"314D40"))
            if layer.kind == .text || (layer.kind == .sticker && layer.shape == nil) {
                Toggle(String(localized: "加入底色", bundle: EPInterfaceLanguage.bundle),isOn:Binding(get:{layer.fill != nil},set:{layer.fill=$0 ? "F4E6C8" : nil}))
                if layer.fill != nil {
                    EPInlineColorPicker(title: String(localized: "底色", bundle: EPInterfaceLanguage.bundle),selection:color(\.fill,fallback:"F4E6C8"))
                }
            }
            Toggle(String(localized: "柔和陰影", bundle: EPInterfaceLanguage.bundle),isOn:Binding(get:{layer.shadow ?? false},set:{layer.shadow=$0}))
            Button(String(localized: "還原文字樣式", bundle: EPInterfaceLanguage.bundle)) {
                layer.fontName=nil; layer.fontSize=nil; layer.fontStyle=nil; layer.ink=nil; layer.fill=nil
                layer.textAlign=nil; layer.bold=nil; layer.shadow=nil; layer.outline=nil
            }.buttonStyle(.bordered)
        }
    }
}

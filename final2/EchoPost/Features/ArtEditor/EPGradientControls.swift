import SwiftUI
#if os(iOS)
import UIKit
#else
import AppKit
#endif

struct EPGradientControls: View {
    @Binding var design: EPCardDesign
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Toggle(String(localized: "自訂漸層色罩", bundle: EPInterfaceLanguage.bundle), isOn: Binding(get: { design.studioOptions.gradientA != nil }, set: { enabled in
                var value = design.studioOptions
                value.gradientA = enabled ? design.palette.swatches[1] : nil
                value.gradientB = enabled ? design.palette.swatches[2] : nil
                if !enabled { value.gradientC = nil }
                design.studio = value
            }))
            if design.studioOptions.gradientA != nil {
                EPInlineColorPicker(title: String(localized: "起始顏色", bundle: EPInterfaceLanguage.bundle), selection: color(\.gradientA, fallback: design.palette.swatches[1]))
                EPInlineColorPicker(title: String(localized: "結束顏色", bundle: EPInterfaceLanguage.bundle), selection: color(\.gradientB, fallback: design.palette.swatches[2]))
                Toggle(String(localized: "加入第三種顏色", bundle: EPInterfaceLanguage.bundle), isOn: Binding(get: { design.studioOptions.gradientC != nil }, set: { enabled in
                    var value = design.studioOptions; value.gradientC = enabled ? design.palette.swatches[3] : nil; design.studio = value
                }))
                if design.studioOptions.gradientC != nil {
                    EPInlineColorPicker(title: String(localized: "中間顏色", bundle: EPInterfaceLanguage.bundle), selection: color(\.gradientC, fallback: design.palette.swatches[3]))
                }
                Slider(value: Binding(get: { design.studioOptions.gradientAngle ?? 0 }, set: { angle in
                    var value = design.studioOptions; value.gradientAngle = angle; design.studio = value
                }), in: -180...180).accessibilityLabel(String(localized: "漸層方向", bundle: EPInterfaceLanguage.bundle))
                Text(String(localized: "淡淡的色罩會套用於卡片整體；照片原檔不變。", bundle: EPInterfaceLanguage.bundle)).font(.caption).foregroundStyle(EPStyle.muted)
            }
        }
    }

    private func color(_ key: WritableKeyPath<EPStudioOptions, String?>, fallback: String) -> Binding<Color> {
        Binding(get: { Color(epHex: design.studioOptions[keyPath: key] ?? fallback) }, set: { color in
            #if os(iOS)
            let source = UIColor(color)
            var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
            guard source.getRed(&r, green: &g, blue: &b, alpha: &a) else { return }
            #else
            guard let source = NSColor(color).usingColorSpace(.deviceRGB) else { return }
            let r = source.redComponent, g = source.greenComponent, b = source.blueComponent
            #endif
            let hex = String(format: "%02X%02X%02X", Int(min(1,max(0,r)) * 255), Int(min(1,max(0,g)) * 255), Int(min(1,max(0,b)) * 255))
            var value = design.studioOptions; value[keyPath: key] = hex; design.studio = value
        })
    }
}

struct EPGradientOverlay: View {
    let options: EPStudioOptions
    var body: some View {
        if let a = options.gradientA, let b = options.gradientB {
            let angle = (options.gradientAngle ?? 0) * .pi / 180
            let colors = [Color(epHex: a)] + (options.gradientC.map { [Color(epHex: $0)] } ?? []) + [Color(epHex: b)]
            LinearGradient(colors: colors,
                           startPoint: UnitPoint(x: 0.5 - cos(angle) * 0.5, y: 0.5 - sin(angle) * 0.5),
                           endPoint: UnitPoint(x: 0.5 + cos(angle) * 0.5, y: 0.5 + sin(angle) * 0.5))
                .opacity(0.18).blendMode(.multiply).allowsHitTesting(false).accessibilityHidden(true)
        }
    }
}

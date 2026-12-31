import SwiftUI
#if os(iOS)
import UIKit
#else
import AppKit
#endif

@MainActor
enum EPLayerImageCache {
    #if os(iOS)
    static let cache = NSCache<NSString, UIImage>()
    #else
    static let cache = NSCache<NSString, NSImage>()
    #endif

    static func image(_ layer: EPDesignLayer) -> Image? {
        guard let encoded = layer.image, encoded.count <= 170_000 else { return nil }
        let key = (layer.id + "-" + String(encoded.hashValue)) as NSString
        #if os(iOS)
        if let source = cache.object(forKey: key) { return Image(uiImage: source) }
        guard let data = Data(base64Encoded: encoded), let source = UIImage(data: data) else { return nil }
        cache.totalCostLimit = 20_000_000
        cache.setObject(source, forKey: key, cost: Int(source.size.width * source.size.height * 4))
        return Image(uiImage: source)
        #else
        if let source = cache.object(forKey: key) { return Image(nsImage: source) }
        guard let data = Data(base64Encoded: encoded), let source = NSImage(data: data) else { return nil }
        cache.totalCostLimit = 20_000_000
        cache.setObject(source, forKey: key, cost: Int(source.size.width * source.size.height * 4))
        return Image(nsImage: source)
        #endif
    }
}

struct EPLayerContent: View {
    let layer: EPDesignLayer
    let design: EPCardDesign
    @ScaledMetric(relativeTo: .body) private var typeSize = 18.0
    private var ink: Color { layer.ink.map { Color(epHex: $0) } ?? design.palette.accent }
    private var font: Font {
        if let name = layer.fontName ?? (layer.fontStyle == nil ? design.fontName : nil), !name.isEmpty {
            let custom = Font.custom(name, size: typeSize * (layer.fontSize ?? 18) / 18)
            return layer.bold == true ? custom.bold() : custom
        }
        if layer.fontSize == nil && layer.fontStyle == nil && layer.bold == nil {
            return .system(.body, design: design.typeface.fontDesign, weight: .medium)
        }
        let family: Font.Design
        switch layer.fontStyle {
        case 0: family = .default
        case 1, 4: family = .serif
        case 2: family = .rounded
        case 3: family = .monospaced
        default: family = design.typeface.fontDesign
        }
        let weight: Font.Weight = layer.bold.map { $0 ? .bold : .regular } ?? .medium
        let value = Font.system(size: typeSize * (layer.fontSize ?? 18) / 18, weight: weight, design: family)
        return layer.fontStyle == 4 ? value.italic() : value
    }
    private var alignment: TextAlignment {
        switch layer.textAlign {
        case 0: .leading
        case 1: .center
        case 2: .trailing
        default: design.centered ? .center : .leading
        }
    }
    var body: some View {
        Group {
            switch layer.kind {
            case .text:
                let glyphs = Text(layer.text).font(font)
                    .tracking(design.studioOptions.tracking).lineSpacing(design.studioOptions.lineSpacing)
                    .multilineTextAlignment(alignment)
                glyphs
                    .background {
                        if let outline = layer.outline {
                            ZStack {
                                ForEach(0..<8, id: \.self) { index in
                                    let angle = Double(index) * Double.pi / 4
                                    glyphs.foregroundStyle(Color(epHex: outline))
                                        .offset(x: cos(angle), y: sin(angle))
                                }
                            }.accessibilityHidden(true)
                        }
                    }
                    .frame(maxWidth: layer.textAlign != nil ? .infinity : nil, alignment: alignment == .leading ? .leading : alignment == .trailing ? .trailing : .center)
                    .padding(8).foregroundStyle(ink)
                    .background(layer.fill.map { Color(epHex: $0) } ?? .clear, in: RoundedRectangle(cornerRadius: 6))
            case .sticker:
                if let shape = layer.shape {
                    EPVectorElement(kind: shape).fill(ink, style: FillStyle(eoFill: true))
                        .frame(height: shape == 11 ? 24 : shape == 10 || shape == 3 ? 50 : 100)
                } else {
                    Image(systemName: layer.sticker.symbol).resizable().scaledToFit()
                        .padding(9).foregroundStyle(ink)
                        .background(layer.fill.map { Color(epHex: $0) } ?? design.palette.paper.opacity(0.8), in: RoundedRectangle(cornerRadius: 8))
                        .frame(maxHeight: 100)
                }
            case .photo:
                if let image = EPLayerImageCache.image(layer) {
                    if let style = layer.photoStyle {
                        EPPhotoStyleSurface(style: style) { image.resizable().scaledToFill() }
                            .aspectRatio(style == 4 ? 1 : 4.0 / 3, contentMode: .fit)
                    } else {
                        image.resizable().scaledToFit().padding(5).background(layer.image?.hasPrefix("iVBOR") == true ? Color.clear : Color.white)
                            .shadow(color: .black.opacity(0.15), radius: 3, y: 2)
                    }
                }
            }
        }
        .shadow(color: layer.shadow == true ? .black.opacity(0.22) : .clear, radius: 4, x: 0, y: 3)
    }
}

struct EPLayerCanvas: View {
    let layers: [EPDesignLayer]
    let design: EPCardDesign
    var body: some View {
        GeometryReader { geometry in
            ForEach(layers) { layer in
                if !layer.hidden {
                    EPLayerContent(layer: layer, design: design)
                        .scaleEffect(x: layer.mirrored == true ? -1 : 1, y: 1)
                        .frame(width: geometry.size.width * layer.width)
                        .scaleEffect(layer.scale)
                        .rotationEffect(.degrees(layer.rotation))
                        .opacity(layer.opacity)
                        .position(x: geometry.size.width * layer.x, y: geometry.size.height * layer.y)
                        .accessibilityLabel(layer.editorTitle)
                }
            }
        }
        .clipped()
        .allowsHitTesting(false)
    }
}


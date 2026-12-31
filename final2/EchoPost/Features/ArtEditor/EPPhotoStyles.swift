import SwiftUI
import ImageIO
#if os(iOS)
import UIKit
#else
import AppKit
#endif


@MainActor
enum EPMainPhotoCache {
    #if os(iOS)
    private static let cache = NSCache<NSString, UIImage>()
    #else
    private static let cache = NSCache<NSString, NSImage>()
    #endif
    static func load(_ url: URL) async -> EPExportPhoto? {
        let key = url.path as NSString
        cache.totalCostLimit = 24_000_000
        if let image = cache.object(forKey: key) {
            #if os(iOS)
            return EPExportPhoto(image: Image(uiImage: image), aspect: image.size.width / max(1,image.size.height))
            #else
            return EPExportPhoto(image: Image(nsImage: image), aspect: image.size.width / max(1,image.size.height))
            #endif
        }
        let thumbnail = await Task.detached(priority: .userInitiated) { () -> CGImage? in
            guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
            return CGImageSourceCreateThumbnailAtIndex(source, 0, [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceShouldCacheImmediately: true,
                kCGImageSourceThumbnailMaxPixelSize: 1600
            ] as CFDictionary)
        }.value
        guard let cg = thumbnail, !Task.isCancelled else { return nil }
        #if os(iOS)
        let image = UIImage(cgImage:cg)
        cache.setObject(image,forKey:key,cost:cg.width*cg.height*4)
        return EPExportPhoto(image:Image(uiImage:image),aspect:CGFloat(cg.width)/CGFloat(max(1,cg.height)))
        #else
        let image = NSImage(cgImage:cg,size:NSSize(width:cg.width,height:cg.height))
        cache.setObject(image,forKey:key,cost:cg.width*cg.height*4)
        return EPExportPhoto(image:Image(nsImage:image),aspect:CGFloat(cg.width)/CGFloat(max(1,cg.height)))
        #endif
    }
}

struct EPPhotoPlaceholder: View {
    var body: some View {
        ZStack {
            Color(epHex: "E9EEEB")
            VStack(spacing: 10) {
                Image(systemName: "photo.badge.plus").font(.system(size: 32))
                Text(String(localized: "加入你的照片", bundle: EPInterfaceLanguage.bundle)).font(.headline)
                Text(String(localized: "選照片後，就能預覽照片樣式", bundle: EPInterfaceLanguage.bundle)).font(.caption)
            }.foregroundStyle(Color(epHex: "637B70")).padding()
        }.accessibilityLabel(String(localized: "照片位置，尚未加入照片", bundle: EPInterfaceLanguage.bundle))
    }
}

enum EPPhotoStyles {
    static var names: [String] { [String(localized: "原圖", bundle: EPInterfaceLanguage.bundle), String(localized: "白色外框", bundle: EPInterfaceLanguage.bundle), String(localized: "黑色外框", bundle: EPInterfaceLanguage.bundle), String(localized: "柔和圓角", bundle: EPInterfaceLanguage.bundle), String(localized: "圓形裁切", bundle: EPInterfaceLanguage.bundle), String(localized: "橢圓裁切", bundle: EPInterfaceLanguage.bundle),
                        String(localized: "拍立得", bundle: EPInterfaceLanguage.bundle), String(localized: "懸浮陰影", bundle: EPInterfaceLanguage.bundle), String(localized: "雙線外框", bundle: EPInterfaceLanguage.bundle), String(localized: "圓角陰影", bundle: EPInterfaceLanguage.bundle), String(localized: "透視卡片", bundle: EPInterfaceLanguage.bundle), String(localized: "底片框", bundle: EPInterfaceLanguage.bundle)] }
    static let ratios: [Double] = [4.0 / 3, 16.0 / 9, 1, 3.0 / 4, 3.0 / 2]
    static var ratioNames: [String] { [String(localized: "橫向 4:3", bundle: EPInterfaceLanguage.bundle), String(localized: "寬幅 16:9", bundle: EPInterfaceLanguage.bundle), String(localized: "正方形", bundle: EPInterfaceLanguage.bundle), String(localized: "直向 3:4", bundle: EPInterfaceLanguage.bundle), String(localized: "橫向 3:2", bundle: EPInterfaceLanguage.bundle)] }
}

struct EPPhotoClip: Shape {
    let style: Int
    func path(in rect: CGRect) -> Path {
        if style == 4 || style == 5 { return Path(ellipseIn: rect) }
        if style == 3 || style == 9 { return Path(roundedRect: rect, cornerRadius: min(rect.width,rect.height) * 0.09) }
        return Path(rect)
    }
}

struct EPPhotoStyleSurface<Content: View>: View {
    let style: Int
    @ViewBuilder let content: Content
    private var inset: CGFloat { [1,2,6,7,9,11].contains(style) ? 8 : style == 8 ? 5 : 0 }
    var body: some View {
        GeometryReader { geometry in
            let extra: CGFloat = style == 6 ? 24 : style == 11 ? 14 : 0
            content
                .frame(width:max(1,geometry.size.width-inset*2),height:max(1,geometry.size.height-inset*2-extra))
                .clipped()
                .clipShape(EPPhotoClip(style:style))
                .overlay {
                    if style == 8 {
                        Rectangle().stroke(.black,lineWidth:2).padding(2)
                        Rectangle().stroke(.white,lineWidth:1).padding(6)
                    }
                }
                .padding(inset).padding(.bottom,extra)
                .frame(width:geometry.size.width,height:geometry.size.height)
                .background(style == 2 || style == 11 ? Color.black : [1,6,7,9].contains(style) ? .white : .clear)
                .clipShape(EPPhotoClip(style:style == 9 ? 9 : 0))
                .overlay {
                    if style == 11 {
                        VStack {
                            holes
                            Spacer()
                            holes
                        }.padding(.horizontal,6).padding(.vertical,3)
                    }
                }
        }
        .rotation3DEffect(.degrees(style == 10 ? -12 : 0),axis:(x:0,y:1,z:0),perspective:0.25)
        .shadow(color:[7,9,10].contains(style) ? .black.opacity(0.25) : .clear,radius:style == 10 ? 10 : 6,x:2,y:5)
    }
    private var holes: some View {
        HStack {
            ForEach(0..<8,id:\.self) { _ in
                RoundedRectangle(cornerRadius:1).fill(.white.opacity(0.85)).frame(height:4)
            }
        }
    }
}

struct EPPhotoFirstCard: View {
    let card: EPCard
    let imageURL: URL?
    let compact: Bool
    private var style: Int { card.cardDesign.studioOptions.photoStyle ?? 0 }
    private var ratio: Double {
        if style == 4 { return 1 }
        if style == 5 { return 1.6 }
        return EPPhotoStyles.ratios[min(4,max(0,card.cardDesign.studioOptions.photoRatio ?? 0))]
    }
    var body: some View {
        VStack(alignment:.leading,spacing:compact ? 12 : 20) {
            EPPhotoStyleSurface(style:style) {
                EPPostcardPhoto(card: card, imageURL: imageURL)
                    .saturation(card.cardDesign.filter.saturation)
                    .contrast(card.cardDesign.filter.contrast)
                    .brightness(card.cardDesign.filter.brightness)
                    .overlay(card.cardDesign.filter.tint.allowsHitTesting(false))
                    .overlay { EPPhotoFrameArt(style: card.cardDesign.photoFrame ?? .plain) }
            }.aspectRatio(ratio,contentMode:.fit).padding(8)
            EPCardCaption(card:card,compact:compact)
        }.padding(compact ? 14 : 24)
    }
}

struct EPPhotoStyleControls: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @Binding var card: EPCard
    let imageURL: URL?
    private func apply(_ index: Int) {
        var design = card.cardDesign
        var options = design.studioOptions
        options.photoStyle = index
        design.studio = options
        card.design = design
    }
    var body: some View {
        VStack(alignment:.leading,spacing:16) {
            EPSectionTitle(title:String(localized: "照片樣式", bundle: EPInterfaceLanguage.bundle),subtitle:imageURL == nil ? String(localized: "先加入自己的照片；下方會用這張照片預覽所有樣式。", bundle: EPInterfaceLanguage.bundle) : String(localized: "每個選項都是同一張照片，只改外框、裁切與陰影。", bundle: EPInterfaceLanguage.bundle))
            LazyVGrid(columns:[GridItem(.adaptive(minimum:typeSize.isAccessibilitySize ? 260 : 125))],spacing:14) {
                ForEach(Array(EPPhotoStyles.names.enumerated()),id:\.element) { index,name in
                    Button { apply(index) } label: {
                        VStack(spacing:10) {
                            EPPhotoStyleSurface(style:index) {
                                EPPhoto(url:imageURL,template:card.template)
                                    .saturation(card.cardDesign.filter.saturation)
                                    .contrast(card.cardDesign.filter.contrast)
                                    .brightness(card.cardDesign.filter.brightness)
                                    .overlay(card.cardDesign.filter.tint.allowsHitTesting(false))
                            }.aspectRatio(index == 4 ? 1 : 1.4,contentMode:.fit).padding(8)
                            Label(name,systemImage:card.cardDesign.studioOptions.photoStyle == index ? "checkmark.circle.fill" : "circle")
                                .font(.caption)
                        }.padding(10).background(EPStyle.card,in:RoundedRectangle(cornerRadius:10))
                    }.buttonStyle(.plain).accessibilityIdentifier("photoStyle\(index)")
                }
            }
            Text(String(localized: "照片比例", bundle: EPInterfaceLanguage.bundle)).font(.headline)
            ratioPicker
            Text(String(localized: "圓形固定為正方形裁切；橢圓固定為橫向。原始照片不會被改寫。", bundle: EPInterfaceLanguage.bundle)).font(.caption).foregroundStyle(EPStyle.muted)
        }
    }
    private var ratioPicker: some View {
        ScrollView(.horizontal) {
            HStack {
                ForEach(Array(EPPhotoStyles.ratioNames.enumerated()),id:\.element) { index,name in
                    Button {
                        var design = card.cardDesign; var options = design.studioOptions
                        options.photoRatio = index; options.photoStyle = options.photoStyle ?? 0
                        design.studio = options; card.design = design
                    } label: {
                        Label(name,systemImage:(card.cardDesign.studioOptions.photoRatio ?? 0) == index ? "checkmark.circle.fill" : "circle")
                    }.buttonStyle(.bordered)
                }
            }
        }.scrollIndicators(.hidden)
    }
}

struct EPPhotoLayerStyleControls: View {
    @Binding var layer: EPDesignLayer
    var body: some View {
        DisclosureGroup(String(localized: "這張照片的樣式", bundle: EPInterfaceLanguage.bundle)) {
            LazyVGrid(columns:[GridItem(.adaptive(minimum:90))],spacing:10) {
                ForEach(Array(EPPhotoStyles.names.enumerated()),id:\.element) { index,name in
                    Button { layer.photoStyle = index } label: {
                        VStack(spacing:7) {
                            EPPhotoStyleSurface(style:index) {
                                if let image = EPLayerImageCache.image(layer) { image.resizable().scaledToFill() }
                                else { EPPhotoPlaceholder() }
                            }.frame(height:65).padding(6)
                            Text(name).font(.caption)
                        }.padding(7).background(layer.photoStyle == index ? EPStyle.green.opacity(0.12) : EPStyle.card,in:RoundedRectangle(cornerRadius:8))
                    }.buttonStyle(.plain)
                }
            }.padding(.top,12)
        }
    }
}


import SwiftUI
import Observation
import PhotosUI
import ImageIO
import UniformTypeIdentifiers

@MainActor @Observable
final class EPDesignLibrary {
    private(set) var items: [EPSavedDesign] = []
    var error: String?
    private let url: URL

    init() {
        url = URL.applicationSupportDirectory.appending(path: "EchoPost/DesignPresets.json")
        if FileManager.default.fileExists(atPath: url.path) {
            do {
                let data = try Data(contentsOf: url)
                guard data.count <= 12_000_000 else { throw EPFailure.message(String(localized: "自訂模板檔案過大。", bundle: EPInterfaceLanguage.bundle)) }
                items = try EPJSON.decoder().decode([EPSavedDesign].self, from: data)
                    .filter { $0.design.isValid }.prefix(20).map { $0 }
            } catch { self.error = String(localized: "自訂模板暫時無法讀取，原檔已保留。", bundle: EPInterfaceLanguage.bundle) }
        }
    }

    func save(name: String, card source: EPCard) throws {
        let card = source.preparedForWriting
        guard error == nil, items.count < 20, card.cardDesign.isValid else {
            throw EPFailure.message(error ?? String(localized: "最多保存 20 組自訂模板。", bundle: EPInterfaceLanguage.bundle))
        }
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, name.count <= 40 else { throw EPFailure.message(String(localized: "請輸入 1～40 字的模板名稱。", bundle: EPInterfaceLanguage.bundle)) }
        var next = items
        next.insert(EPSavedDesign(name: name, template: card.template, design: card.cardDesign), at: 0)
        try persist(next)
    }

    func remove(_ id: String) throws { try persist(items.filter { $0.id != id }) }

    private func persist(_ next: [EPSavedDesign]) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try EPJSON.encodeDocument(next).write(to: url, options: .atomic)
        items = next
    }
}

struct EPSavedDesignControls: View {
    let library: EPDesignLibrary
    @Binding var card: EPCard
    var onApply: () -> Void = {}
    @State private var error: String?
    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            Text(String(localized: "保存你自己的排版，下次一鍵套用。", bundle: EPInterfaceLanguage.bundle)).font(.callout)
            if library.items.isEmpty { Text(String(localized: "展開下方的「設計操作與自訂模板」即可保存。", bundle: EPInterfaceLanguage.bundle)).foregroundStyle(EPStyle.muted) }
            ForEach(library.items) { item in
                HStack {
                    Button {
                        card.template = item.template; card.design = item.design
                        onApply()
                    } label: {
                        VStack(alignment: .leading, spacing: 5) {
                            Text(item.name).font(.headline)
                            Text(item.template.title).font(.caption).foregroundStyle(EPStyle.muted)
                        }.frame(maxWidth: .infinity, alignment: .leading)
                    }.buttonStyle(.plain)
                    Button(String(localized: "刪除", bundle: EPInterfaceLanguage.bundle), systemImage: "trash", role: .destructive) {
                        do { try library.remove(item.id) } catch { self.error = error.localizedDescription }
                    }.labelStyle(.iconOnly)
                }.padding(14).background(EPStyle.card, in: RoundedRectangle(cornerRadius: 12))
            }
            if let error = error ?? library.error { Text(error).font(.caption).foregroundStyle(.red) }
        }
    }
}

struct EPWaveControls: View {
    @Binding var design: EPCardDesign
    let samples: [Double]
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(String(localized: "聲音指紋", bundle: EPInterfaceLanguage.bundle)).font(.system(.title3, design: .serif))
            Text(String(localized: "以下圖形依這張卡片的錄音振幅繪製。樂譜是抽象視覺，不代表音高轉譜。", bundle: EPInterfaceLanguage.bundle))
                .font(.caption).foregroundStyle(EPStyle.muted)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 130))], spacing: 12) {
                ForEach(EPWaveStyle.allCases) { style in
                    Button {
                        var options = design.studioOptions; options.wave = style; design.studio = options
                        design.showWaveform = true
                    } label: {
                        VStack(spacing: 8) {
                            EPArtWave(samples: samples, style: style, color: design.palette.accent).frame(height: 64)
                                .background(design.palette.paper, in: RoundedRectangle(cornerRadius: 5))
                            Label(style.title, systemImage: design.studioOptions.wave == style ? "checkmark.circle.fill" : "circle").font(.caption)
                        }.padding(13).background(EPStyle.card, in: RoundedRectangle(cornerRadius: 12))
                    }.buttonStyle(.plain).foregroundStyle(EPStyle.green)
                }
            }
            Toggle(String(localized: "在卡片資訊區顯示音波", bundle: EPInterfaceLanguage.bundle), isOn: $design.showWaveform)
        }
    }
}

struct EPFinishControls: View {
    @Binding var design: EPCardDesign
    private var options: Binding<EPStudioOptions> {
        Binding(get: { design.studioOptions }, set: { design.studio = $0 })
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(String(localized: "紙張與印刷", bundle: EPInterfaceLanguage.bundle)).font(.system(.title3, design: .serif))
            EPPaperPicker(design: $design)
            Picker(String(localized: "邊框", bundle: EPInterfaceLanguage.bundle), selection: options.border) {
                ForEach(Array(EPArtCatalog.borders.enumerated()), id: \.element) { index, title in Text(title).tag(index) }
            }
            Picker(String(localized: "信封", bundle: EPInterfaceLanguage.bundle), selection: options.envelope) {
                ForEach(Array(EPArtCatalog.envelopes.enumerated()), id: \.element) { index, title in Text(title).tag(index) }
            }
            Picker(String(localized: "郵戳", bundle: EPInterfaceLanguage.bundle), selection: options.postmark) {
                ForEach(Array(EPArtCatalog.postmarks.enumerated()), id: \.element) { index, title in Text(title).tag(index) }
            }
            Divider()
            EPGradientControls(design: $design)
            Divider()
            Text(String(localized: "文字細節", bundle: EPInterfaceLanguage.bundle)).font(.headline)
            Slider(value: options.tracking, in: -1...8) { Text(String(localized: "字距", bundle: EPInterfaceLanguage.bundle)) }
            Text(String(localized: "字距 \(design.studioOptions.tracking.formatted(.number.precision(.fractionLength(1))))", bundle: EPInterfaceLanguage.bundle)).font(.caption)
            Slider(value: options.lineSpacing, in: 0...20) { Text(String(localized: "行距", bundle: EPInterfaceLanguage.bundle)) }
            Text(String(localized: "行距 \(Int(design.studioOptions.lineSpacing))", bundle: EPInterfaceLanguage.bundle)).font(.caption)
            EPEnvelope(sender: String(localized: "給遠方的你", bundle: EPInterfaceLanguage.bundle), style: design.studioOptions.envelope, postmark: design.studioOptions.postmark)
                .padding(.vertical, 8)
        }.pickerStyle(.menu).tint(EPStyle.green)
    }
}

struct EPLayerControls: View {
    @Binding var design: EPCardDesign
    @Binding var selection: String?
    @Binding var notice: String?
    @State private var section = 0
    private var selected: EPDesignLayer? { design.studioOptions.layers.first { $0.id == selection } }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if let layer = selected {
                HStack(spacing: 12) {
                    Button(epText("返回圖層清單", "Back to layers"), systemImage: "chevron.left") { selection = nil }
                    Text(layer.editorTitle).font(.subheadline.bold()).lineLimit(1)
                    Spacer()
                    Button(layer.locked ? String(localized: "解除鎖定", bundle: EPInterfaceLanguage.bundle) : String(localized: "鎖定", bundle: EPInterfaceLanguage.bundle), systemImage: layer.locked ? "lock.fill" : "lock.open") {
                        update { $0.locked.toggle() }
                    }
                    Button(layer.hidden ? String(localized: "顯示", bundle: EPInterfaceLanguage.bundle) : String(localized: "隱藏", bundle: EPInterfaceLanguage.bundle), systemImage: layer.hidden ? "eye.slash" : "eye") {
                        update { $0.hidden.toggle() }
                    }
                    Button(epText("複製圖層", "Duplicate layer"), systemImage: "square.on.square") { duplicate() }
                        .disabled(layer.locked || design.studioOptions.layers.count >= 12)
                    Button(epText("刪除圖層", "Delete layer"), systemImage: "trash", role: .destructive) {
                        var value = design.studioOptions
                        value.layers.removeAll { $0.id == layer.id }
                        design.studio = value
                        selection = nil
                    }.disabled(layer.locked)
                }
                .labelStyle(.iconOnly)
                .buttonStyle(.bordered)
                .controlSize(.small)
                HStack {
                    Button(epText("翻轉", "Flip"), systemImage: "arrow.left.and.right") { update { $0.mirrored = $0.mirrored != true } }
                    Button(epText("上移", "Raise"), systemImage: "square.2.layers.3d.top.filled") { reorder(1) }
                    Button(epText("下移", "Lower"), systemImage: "square.2.layers.3d.bottom.filled") { reorder(-1) }
                    Menu {
                        if layer.groupID != nil {
                            Button(epText("離開群組", "Leave group")) { update { $0.groupID = nil } }
                        }
                        ForEach(design.studioOptions.layers.filter { $0.id != layer.id && !$0.locked }) { other in
                            Button(other.editorTitle) {
                                var state = design.studioOptions
                                let group = other.groupID ?? UUID()
                                for i in state.layers.indices where [other.id, layer.id].contains(state.layers[i].id) {
                                    state.layers[i].groupID = group
                                }
                                design.studio = state
                            }
                        }
                    } label: { Label(epText("群組移動", "Move together"), systemImage: layer.groupID == nil ? "link" : "link.circle.fill") }
                }.labelStyle(.iconOnly).buttonStyle(.bordered).controlSize(.large).disabled(layer.locked)
                Picker(epText("圖層工具", "Layer tools"), selection: $section) {
                    Text(String(localized: "樣式", bundle: EPInterfaceLanguage.bundle)).tag(0)
                    Text(String(localized: "位置", bundle: EPInterfaceLanguage.bundle)).tag(1)
                }.pickerStyle(.segmented)
                if layer.locked {
                    Label(String(localized: "已鎖定，點上方鎖頭即可編輯。", bundle: EPInterfaceLanguage.bundle), systemImage: "lock.fill").font(.callout)
                } else if section == 0 {
                    if layer.kind == .text {
                        HStack {
                            TextField(String(localized: "自由文字", bundle: EPInterfaceLanguage.bundle), text: textField, axis: .vertical)
                                .textFieldStyle(.roundedBorder)
                            EPFontChoice(fontName: field(\.fontName, fallback: nil), title: layer.text, compact: true)
                                .fixedSize()
                        }
                    }
                    if layer.kind != .photo {
                        EPLayerStyleControls(layer: Binding(get: { selected ?? layer }, set: { edited in update { $0 = edited } }))
                    } else {
                        EPPhotoLayerStyleControls(layer: Binding(get: { selected ?? layer }, set: { edited in update { $0 = edited } }))
                    }
                    Text(String(localized: "透明度", bundle: EPInterfaceLanguage.bundle)).font(.caption)
                    Slider(value: field(\.opacity, fallback: 1), in: 0...1).accessibilityLabel(epText("圖層透明度", "Layer opacity"))
                } else if section == 1 {
                    Text(String(localized: "左右位置", bundle: EPInterfaceLanguage.bundle)).font(.caption)
                    Slider(value: field(\.x, fallback: 0.5), in: 0.03...0.97).accessibilityLabel(epText("圖層左右位置", "Horizontal layer position"))
                    Text(String(localized: "上下位置", bundle: EPInterfaceLanguage.bundle)).font(.caption)
                    Slider(value: field(\.y, fallback: 0.5), in: 0.03...0.97).accessibilityLabel(epText("圖層上下位置", "Vertical layer position"))
                    Text(epText("圖層寬度", "Layer width")).font(.caption)
                    Slider(value: field(\.width, fallback: 0.45), in: 0.15...0.9).accessibilityLabel(epText("圖層寬度", "Layer width"))
                    Text(String(localized: "大小", bundle: EPInterfaceLanguage.bundle)).font(.caption)
                    Slider(value: field(\.scale, fallback: 1), in: 0.3...2.5).accessibilityLabel(epText("圖層大小", "Layer size"))
                    Text(String(localized: "旋轉角度", bundle: EPInterfaceLanguage.bundle)).font(.caption)
                    Slider(value: field(\.rotation, fallback: 0), in: -180...180).accessibilityLabel(epText("圖層角度", "Layer rotation"))
                    HStack {
                        Button(String(localized: "靠左", bundle: EPInterfaceLanguage.bundle)) { update { $0.x = min(0.5, max(0.03, $0.width * $0.scale / 2)) } }
                        Button(String(localized: "水平置中", bundle: EPInterfaceLanguage.bundle)) { update { $0.x = 0.5 } }
                        Button(String(localized: "靠右", bundle: EPInterfaceLanguage.bundle)) { update { $0.x = max(0.5, min(0.97, 1 - $0.width * $0.scale / 2)) } }
                    }.font(.caption).buttonStyle(.bordered)
                    Button(String(localized: "重設角度", bundle: EPInterfaceLanguage.bundle)) { update { $0.rotation = 0 } }.buttonStyle(.bordered)
                }
            }
            if selected == nil {
                if design.studioOptions.layers.isEmpty {
                    Text(epText("從「新增」加入文字或貼紙，就能在這裡排序和群組。", "Add text or stickers to arrange and group them here.")).foregroundStyle(.secondary)
                }
                ForEach(design.studioOptions.layers.reversed()) { layer in
                    Button { selection = layer.id; section = 0 } label: {
                        HStack {
                            if let shape = layer.shape, layer.kind == .sticker {
                                EPVectorElement(kind: shape).fill(EPStyle.green, style: FillStyle(eoFill: true))
                                    .frame(width: 24, height: 24).accessibilityHidden(true)
                            } else {
                                Image(systemName: layer.kind == .text ? "textformat" : layer.kind == .photo ? "photo" : layer.sticker.symbol)
                                    .frame(width: 24, height: 24).accessibilityHidden(true)
                            }
                            Text(layer.editorTitle).lineLimit(1)
                            Spacer()
                            if layer.locked { Image(systemName: "lock.fill") }
                            if layer.hidden { Image(systemName: "eye.slash") }
                        }.padding(11).background(selection == layer.id ? EPStyle.green.opacity(0.1) : EPStyle.card, in: RoundedRectangle(cornerRadius: 10))
                    }.buttonStyle(.plain)
                }
                Text(String(localized: "在上方卡片拖曳、雙指縮放或旋轉。也能用下方滑桿精確調整，中心與邊界會自動吸附。", bundle: EPInterfaceLanguage.bundle))
                    .font(.caption).foregroundStyle(EPStyle.muted)
            }
        }
        .onChange(of: selection) { _, _ in section = 0 }
    }

    private var textField: Binding<String> {
        Binding(get: { selected?.text ?? "" }, set: { value in update { $0.text = String(value.prefix(120)) } })
    }
    private func field<T>(_ key: WritableKeyPath<EPDesignLayer, T>, fallback: T) -> Binding<T> {
        Binding(get: { selected?[keyPath: key] ?? fallback }, set: { value in update { $0[keyPath: key] = value } })
    }
    private func update(_ operation: (inout EPDesignLayer) -> Void) {
        var value = design.studioOptions
        guard let index = value.layers.firstIndex(where: { $0.id == selection }) else { return }
        operation(&value.layers[index]); design.studio = value
    }
    private func reorder(_ offset: Int) {
        var state = design.studioOptions
        guard let i = state.layers.firstIndex(where: { $0.id == selection }),
              state.layers.indices.contains(i + offset), !state.layers[i + offset].locked else { return }
        state.layers.swapAt(i, i + offset)
        design.studio = state
    }
    private func duplicate() {
        var value = design.studioOptions
        guard var layer = selected, value.layers.count < 12 else { return }
        if layer.kind == .photo && value.layers.filter({ $0.kind == .photo }).count >= 3 {
            notice = epText("最多加入三個照片圖層。", "You can add up to three photo layers.")
            return
        }
        layer.groupID = nil
        layer.id = UUID().uuidString
        layer.x = min(0.97, layer.x + 0.04); layer.y = min(0.97, layer.y + 0.04)
        guard value.layers.reduce(0, { $0 + ($1.image?.count ?? 0) }) + (layer.image?.count ?? 0) <= 500_000 else {
            notice = String(localized: "照片資料已達上限。", bundle: EPInterfaceLanguage.bundle); return
        }
        value.layers.append(layer); design.studio = value; selection = layer.id
    }

}

enum EPPhotoPalette {
    static func thumbnail(_ data: Data) throws -> Data {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: 600
              ] as CFDictionary) else { throw EPFailure.message(String(localized: "照片無法讀取。", bundle: EPInterfaceLanguage.bundle)) }
        for quality in [0.65, 0.45, 0.25] {
            let output = NSMutableData()
            guard let destination = CGImageDestinationCreateWithData(output, UTType.jpeg.identifier as CFString, 1, nil) else { continue }
            CGImageDestinationAddImage(destination, image, [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)
            if CGImageDestinationFinalize(destination), output.length <= 120_000 { return output as Data }
        }
        throw EPFailure.message(String(localized: "照片壓縮後仍太大，請選另一張。", bundle: EPInterfaceLanguage.bundle))
    }

    static func match(url: URL?) throws -> EPPalette {
        guard let url, let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
            throw EPFailure.message(String(localized: "請先選擇自己的照片，再使用自動配色。", bundle: EPInterfaceLanguage.bundle))
        }
        var pixels = [UInt8](repeating: 0, count: 16 * 16 * 4)
        let success = pixels.withUnsafeMutableBytes { bytes -> Bool in
            guard let context = CGContext(data: bytes.baseAddress, width: 16, height: 16, bitsPerComponent: 8, bytesPerRow: 64, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: 16, height: 16)); return true
        }
        guard success else { throw EPFailure.message(String(localized: "照片配色分析未成功。", bundle: EPInterfaceLanguage.bundle)) }
        var average = [0.0, 0.0, 0.0]
        for i in 0..<256 {
            for c in 0..<3 { average[c] += Double(pixels[i * 4 + c]) / (255 * 256) }
        }
        return EPPalette.allCases.min { distance($0, average) < distance($1, average) } ?? .forest
    }

    private static func distance(_ palette: EPPalette, _ rgb: [Double]) -> Double {
        let number = UInt64(palette.swatches[2], radix: 16) ?? 0
        let values = [Double((number >> 16) & 255) / 255, Double((number >> 8) & 255) / 255, Double(number & 255) / 255]
        return zip(values, rgb).reduce(0) { $0 + pow($1.0 - $1.1, 2) }
    }
}

struct EPPaperPicker: View {
    @Binding var design: EPCardDesign

    var body: some View {
        let current = design.studioOptions
        VStack(alignment: .leading, spacing: 10) {
            Text(String(localized: "紙張材質", bundle: EPInterfaceLanguage.bundle)).font(.headline)
            ScrollView(.horizontal) {
                HStack(spacing: 10) {
                    ForEach(Array(EPArtCatalog.papers.enumerated()), id: \.element) { index, name in
                        let selected = current.paper == index
                        Button {
                            var options = design.studioOptions
                            options.paper = index
                            if options.grain == 0 { options.grain = 0.12 }
                            design.studio = options
                        } label: {
                            VStack(spacing: 6) {
                                design.palette.paper
                                    .overlay { EPPaperTexture(kind: index, intensity: 0.16, color: design.palette.accent) }
                                    .frame(width: 96, height: 62)
                                    .clipShape(RoundedRectangle(cornerRadius: 9))
                                    .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(selected ? EPStyle.green : EPStyle.line, lineWidth: selected ? 2 : 1))
                                Text(name).font(.caption)
                            }
                        }.buttonStyle(.plain).accessibilityAddTraits(selected ? .isSelected : [])
                    }
                }
            }
            if current.paper != 0 {
                Text("材質強度 \(Double(current.grain) * 5, format: .percent.precision(.fractionLength(0)))").font(.caption.monospacedDigit())
                Slider(value: Binding(get: { design.studioOptions.grain }, set: { strength in
                    var options = design.studioOptions
                    options.grain = strength
                    design.studio = options
                }), in: 0...0.2).accessibilityLabel(String(localized: "材質強度", bundle: EPInterfaceLanguage.bundle))
            }
        }
    }
}

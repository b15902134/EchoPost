import SwiftUI
import PhotosUI

struct EPEditorInspector: View {
    @Binding var card: EPCard
    let imageURL: URL?
    @Bindable var session: EPEditorSession
    @Binding var notice: String?
    @State private var browsing = false
    @State private var picking = false
    @State private var layerPhoto: PhotosPickerItem?
    @State private var family = "全部"
    private var photoDesign: Binding<EPCardDesign> {
        Binding(get: { card.displayingPhoto(session.albumPage).cardDesign },
                set: { card.updatePhotoDesign($0, page: session.albumPage) })
    }
    private var design: Binding<EPCardDesign> { Binding(get:{card.cardDesign},set:{card.design=$0}) }
    private var options: Binding<EPStudioOptions> {
        Binding(get: { card.cardDesign.studioOptions }, set: { design.studio.wrappedValue = $0 })
    }

    private func control(_ title: String, _ key: WritableKeyPath<EPStudioOptions, Double?>,
                         _ range: ClosedRange<Double>, _ fallback: Double) -> some View {
        let value = Binding<Double>(
            get: { options.wrappedValue[keyPath: key] ?? fallback },
            set: { if $0.isFinite { options.wrappedValue[keyPath: key] = min(range.upperBound, max(range.lowerBound, $0)) } }
        )
        return VStack(alignment: .leading) {
            HStack {
                Text(title)
                Spacer()
                Text(value.wrappedValue, format: .number.precision(.fractionLength(0...2))).monospacedDigit()
            }.font(.caption)
            Slider(value: value, in: range).accessibilityLabel(title)
        }
    }

    private func insert(_ kind: EPLayerKind, sticker: EPCardSticker = .heart, shape: Int? = nil, image: String? = nil, transparent: Bool = false) {
        var value = card.cardDesign
        var options = value.studioOptions
        guard options.layers.count < 12 else { return }
        var layer = EPDesignLayer()
        layer.kind = kind
        layer.sticker = sticker
        layer.shape = shape
        layer.image = image
        if kind == .photo { layer.photoStyle = transparent ? nil : 0 }
        options.layers.append(layer)
        guard options.isValid else {
            notice = epText("已達照片圖層或容量上限。", "Photo layer or storage limit reached.")
            return
        }
        value.studio = options
        card.design = value
        session.selectedLayer = layer.id
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment:.leading,spacing:18) {
                    if let notice { Text(notice).font(.caption).foregroundStyle(EPStyle.muted) }
                    switch session.tool {
                    case .templates:
                        #if os(iOS)
                        EPStudioRecommendations(card:$card,imageURL:imageURL)
                        #endif
                        Button(epText("瀏覽模板", "Browse templates"), systemImage: "rectangle.grid.2x2") { browsing = true }
                            .buttonStyle(EPPrimaryButton(filled: true))
                            .sheet(isPresented: $browsing) {
                                NavigationStack {
                                    ScrollView {
                                        EPTemplateCatalog(onSelect: { browsing = false; session.showBack = false }, card: $card, imageURL: imageURL, family: $family).padding()
                                    }
                                        .navigationTitle(epText("模板", "Templates"))
                                        .toolbar { Button(epText("關閉", "Close")) { browsing = false } }
                                }
                            }
                    case .layers:
                        EPLayerControls(design: design, selection: $session.selectedLayer, notice: $notice)
                    case .add:
                        if session.selectedLayer == nil {
                            #if os(iOS)
                            EPStudioExtras(insert:{ insert(.photo,image:$0,transparent:true) },notice:$notice)
                                .disabled(options.wrappedValue.layers.count >= 12 || options.wrappedValue.layers.filter { $0.kind == .photo }.count >= 3)
                            #endif
                            Button(epText("貼紙素材庫", "Sticker library"), systemImage: "seal") { picking = true }
                                .buttonStyle(.bordered).disabled(options.wrappedValue.layers.count >= 12)
                                .sheet(isPresented: $picking) {
                                    EPStickerPicker { sticker in
                                        insert(.sticker, sticker: sticker)
                                        picking = false
                                    }
                                }
                            Menu {
                                ForEach(EPVectorElement.names.indices, id: \.self) { index in
                                    Button(EPVectorElement.names[index]) { insert(.sticker, shape: index) }
                                }
                            } label: { Label(epText("新增形狀", "Add shape"), systemImage: "square.on.circle") }
                                .buttonStyle(.bordered).disabled(options.wrappedValue.layers.count >= 12)
                            PhotosPicker(selection: $layerPhoto, matching: .images) {
                                Label(epText("拼貼照片", "Photo layer"), systemImage: "photo.on.rectangle")
                            }
                            .buttonStyle(.bordered)
                            .disabled(options.wrappedValue.layers.count >= 12 || options.wrappedValue.layers.filter { $0.kind == .photo }.count >= 3)
                            .task(id: layerPhoto) {
                                guard let selection = layerPhoto else { return }
                                defer { if layerPhoto == selection { layerPhoto = nil } }
                                do {
                                    guard let data = try await selection.loadTransferable(type: Data.self) else {
                                        throw EPFailure.message(epText("無法讀取照片", "Unable to load photo"))
                                    }
                                    let encoded = try await Task.detached(priority: .userInitiated) {
                                        try EPImages.jpeg(data, pixels: 560, limit: 123_000).base64EncodedString()
                                    }.value
                                    guard !Task.isCancelled, layerPhoto == selection else { return }
                                    insert(.photo, image: encoded)
                                } catch {
                                    if !Task.isCancelled { notice = error.localizedDescription }
                                }
                            }
                            EPFontChoice(fontName: design.fontName, title: card.displayTitle)
                            Button(String(localized: "新增文字", bundle: EPInterfaceLanguage.bundle), systemImage: "plus") { insert(.text) }
                                .buttonStyle(.bordered)
                                .disabled(card.cardDesign.studioOptions.layers.count >= 12)
                        }
                        EPLayerControls(design: design, selection: $session.selectedLayer, notice: $notice)
                    case .color:
                        if !card.waveform.isEmpty {
                            Button(epText("套用聲音配色","Apply sound palette"),systemImage:"waveform") {
                                let samples=card.waveform
                                let level=samples.reduce(0,+)/Double(samples.count)
                                let change=zip(samples,samples.dropFirst()).reduce(0.0){ $0+abs($1.0-$1.1) }/Double(samples.count)
                                var value=card.cardDesign
                                value.applyPalette(change>0.22 ? .risoInk : (level>0.62 ? .sunset : (level>0.32 ? .forest : .nightRadio)))
                                card.design=value
                            }
                        }
                        EPColorControls(design: design, template: card.template)
                        DisclosureGroup(String(localized: "背景色罩與紙張", bundle: EPInterfaceLanguage.bundle)) { EPBackgroundLibrary(design:design) }
                    case .adjust:
                        Picker(String(localized: "調整對象", bundle: EPInterfaceLanguage.bundle),selection:$session.adjustSection) {
                            ForEach(["照片","排版","音波","材質"],id:\.self) { Text(EPInterfaceLabel.title($0)).tag($0) }
                        }.pickerStyle(.menu)
                        .onChange(of: session.adjustSection) { _, section in
                            if section == "音波" { session.showBack = true }
                            if section == "照片" { session.showBack = false }
                        }
                        switch session.adjustSection {
                        case "照片":
                            control(String(localized: "亮度", bundle: EPInterfaceLanguage.bundle), \.exposure, -0.5...0.5, 0)
                            control(epText("色溫", "Warmth"), \.warmth, -1...1, 0)
                            control(String(localized: "不透明度", bundle: EPInterfaceLanguage.bundle), \.photoOpacity, 0...1, 1)
                            EPPhotoControls(design:photoDesign,imageURL:session.albumPage == 0 ? imageURL : nil,notice:$notice)
                        case "排版":
                            EPFontChoice(fontName: design.fontName, title: card.title)
                            control(String(localized: "標題大小", bundle: EPInterfaceLanguage.bundle), \.headingSize, 8...72, 22)
                            Text(String(localized: "字距", bundle: EPInterfaceLanguage.bundle)).font(.caption)
                            Slider(value: options.tracking, in: -1...8).accessibilityLabel(String(localized: "字距", bundle: EPInterfaceLanguage.bundle))
                            Text(String(localized: "行距", bundle: EPInterfaceLanguage.bundle)).font(.caption)
                            Slider(value: options.lineSpacing, in: 0...20).accessibilityLabel(String(localized: "行距", bundle: EPInterfaceLanguage.bundle))
                            EPTypeControls(design:design)
                        case "音波":
                            control(String(localized: "音波粗細", bundle: EPInterfaceLanguage.bundle), \.waveWeight, 0.5...2, 1)
                            ColorPicker(String(localized: "音波顏色", bundle: EPInterfaceLanguage.bundle), selection: Binding(
                                get: { options.wrappedValue.waveColor.map { Color(epHex: $0) } ?? card.cardDesign.palette.accent },
                                set: { options.waveColor.wrappedValue = EPArtColor.hex($0) }
                            ), supportsOpacity: false)
                            EPWaveControls(design:design,samples:card.waveform)
                        default: EPFinishControls(design:design)
                        }
                    }
                }.padding(16).id("inspectorTop")
            }
            .onChange(of: session.tool) { _, _ in
                notice = nil
                proxy.scrollTo("inspectorTop", anchor: .top)
            }
            .onChange(of: session.selectedLayer) { _, _ in
                proxy.scrollTo("inspectorTop", anchor: .top)
            }
        }
        .background(EPStyle.card).scrollDismissesKeyboard(.interactively)
            .accessibilityIdentifier("editorInspector")
    }
}

private struct EPStickerPicker: View {
    let choose: (EPCardSticker) -> Void
    @Environment(\.dismiss) private var dismiss
    @AppStorage("EchoPost.stickers.favorites") private var favorites = ""
    @AppStorage("EchoPost.stickers.recent") private var recent = ""
    @State private var query = ""
    @State private var scope = 0

    private var items: [EPCardSticker] {
        let all = EPCardSticker.allCases.filter { $0 != .none }
        let group: [EPCardSticker]
        switch scope {
        case 1: group = favorites.split(separator: ",").compactMap { EPCardSticker(rawValue: String($0)) }
        case 2: group = recent.split(separator: ",").compactMap { EPCardSticker(rawValue: String($0)) }
        case 3: group = all.filter { $0.editorCategory == EPInterfaceLabel.title("聲音") || $0 == .music }
        case 4: group = all.filter { $0.editorCategory == EPInterfaceLabel.title("自然") || [.sparkle, .flower].contains($0) }
        case 5: group = all.filter { $0.editorCategory == EPInterfaceLabel.title("旅行") || $0 == .airplane }
        case 6: group = all.filter { $0.editorCategory == EPInterfaceLabel.title("動物") }
        default: group = all
        }
        return group.filter { query.isEmpty || ($0.editorName + " " + $0.title + " " + $0.symbol).localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        NavigationStack {
            List {
                Picker(epText("分類", "Category"), selection: $scope) {
                    Text(epText("全部", "All")).tag(0)
                    Text(epText("最愛", "Favorites")).tag(1)
                    Text(epText("最近使用", "Recent")).tag(2)
                    Text(epText("聲音", "Sound")).tag(3)
                    Text(epText("自然", "Nature")).tag(4)
                    Text(epText("旅行", "Travel")).tag(5)
                    Text(epText("動物", "Animals")).tag(6)
                }
                if items.isEmpty { ContentUnavailableView.search(text: query) }
                ForEach(items) { sticker in
                    let saved = favorites.split(separator: ",").map(String.init)
                    let liked = saved.contains(sticker.id)
                    HStack {
                        Button {
                            let previous = recent.split(separator: ",").map(String.init).filter { $0 != sticker.id }
                            recent = ([sticker.id] + previous.prefix(15)).joined(separator: ",")
                            choose(sticker)
                        } label: {
                            Label(sticker.editorName, systemImage: sticker.symbol).frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        }
                        Button {
                            favorites = (liked ? saved.filter { $0 != sticker.id } : [sticker.id] + saved).joined(separator: ",")
                        } label: {
                            Image(systemName: liked ? "heart.fill" : "heart").frame(width: 44, height: 44)
                        }.accessibilityLabel(liked ? epText("移除最愛", "Remove favorite") : epText("加入最愛", "Favorite"))
                    }.buttonStyle(.borderless)
                }
            }
            .navigationTitle(epText("貼紙素材庫", "Sticker library"))
            .searchable(text: $query)
            .toolbar { Button(epText("關閉", "Close")) { dismiss() } }
        }
    }
}

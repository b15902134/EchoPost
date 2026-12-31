import SwiftUI
import PhotosUI
import UniformTypeIdentifiers

struct EPColorControls: View {
    @Binding var design: EPCardDesign
    let template: EPTemplate

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(design.usesCustomPalette == true ? design.palette.title : String(localized: "模板原色", bundle: EPInterfaceLanguage.bundle))
                    .font(.subheadline.bold())
                Spacer()
                Button(String(localized: "還原原色", bundle: EPInterfaceLanguage.bundle)) {
                    design.palette = EPCardDesign.preset(for: template).palette
                    design.usesCustomPalette = nil
                }
                .disabled(design.usesCustomPalette != true && design.palette == EPCardDesign.preset(for: template).palette)
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 125))], spacing: 13) {
                ForEach(EPPalette.allCases) { palette in
                    Button { design.applyPalette(palette) } label: {
                        VStack(spacing: 10) {
                            HStack(spacing: 0) {
                                ForEach(palette.swatches, id: \.self) { hex in
                                    Color(epHex: hex)
                                }
                            }.frame(height: 30).clipShape(RoundedRectangle(cornerRadius: 8))
                            Label(palette.title, systemImage: design.usesCustomPalette == true && design.palette == palette ? "checkmark.circle.fill" : "circle")
                                .font(.caption)
                        }.padding(6).contentShape(Rectangle())
                    }.buttonStyle(.plain).foregroundStyle(EPStyle.green)
                        .accessibilityAddTraits(design.usesCustomPalette == true && design.palette == palette ? .isSelected : [])
                }
            }
        }
    }
}

struct EPFontChoice: View {
    @Binding var fontName: String?
    let title: String
    var compact = false
    @State private var showingFonts = false

    var body: some View {
        Button {
            showingFonts = true
        } label: {
            HStack {
                Label(String(localized: "選擇字體", bundle: EPInterfaceLanguage.bundle), systemImage: "textformat")
                if !compact {
                    Spacer()
                    Text(EPInstalledFont.favorites.first { $0.0 == fontName }?.1 ?? fontName ?? String(localized: "預設", bundle: EPInterfaceLanguage.bundle)).font(.caption).lineLimit(1)
                    Image(systemName: "chevron.right").font(.caption)
                }
            }
        }
        .buttonStyle(.bordered)
        .sheet(isPresented: $showingFonts) {
            NavigationStack {
                ScrollView {
                    EPFontPicker(fontName: $fontName, title: title).padding()
                }
                .navigationTitle(String(localized: "選擇字體", bundle: EPInterfaceLanguage.bundle))
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button(String(localized: "完成", bundle: EPInterfaceLanguage.bundle)) { showingFonts = false }
                    }
                }
            }
        }
    }
}

struct EPFontPicker: View {
    @Binding var fontName: String?
    let title: String
    @State private var query = ""
    @State private var chineseOnly = false
    @State private var installed: [EPInstalledFont] = []
    @State private var importing = false
    @State private var importStatus: String?

    private var fonts: [EPInstalledFont] {
        installed.filter { font in
            (!chineseOnly || font.supportsChinese) &&
                (query.isEmpty || font.name.localizedCaseInsensitiveContains(query) || font.id.localizedCaseInsensitiveContains(query))
        }
    }

    var body: some View {
        LazyVStack(alignment: .leading, spacing: 10) {
            TextField(String(localized: "搜尋字型，例如 PingFang、Arial", bundle: EPInterfaceLanguage.bundle), text: $query)
                .textFieldStyle(.roundedBorder)
                .autocorrectionDisabled()
            Toggle(String(localized: "只看支援繁體中文的字型", bundle: EPInterfaceLanguage.bundle), isOn: $chineseOnly).font(.subheadline)
            HStack {
                Button(String(localized: "匯入字型", bundle: EPInterfaceLanguage.bundle), systemImage: "square.and.arrow.down") { importing = true }
                Spacer()
                Button(String(localized: "使用原本字型", bundle: EPInterfaceLanguage.bundle)) { fontName = nil }.disabled(fontName == nil)
            }
            Text(String(localized: "共 \(fonts.count) 款字型", bundle: EPInterfaceLanguage.bundle)).font(.caption).foregroundStyle(.secondary)
            if let importStatus { Text(importStatus).font(.caption) }
            if fonts.isEmpty && !installed.isEmpty {
                Text(String(localized: "找不到符合的已安裝字型。", bundle: EPInterfaceLanguage.bundle)).foregroundStyle(.secondary)
            }
            ForEach(fonts) { font in
                let selected = fontName == font.id
                Button { fontName = font.id } label: {
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 5) {
                            Text(font.name).font(.subheadline).foregroundStyle(EPStyle.muted)
                            Text(!title.isEmpty ? title : String(localized: "明信片  Aa Bb 123", bundle: EPInterfaceLanguage.bundle))
                                .font(.custom(font.id, size: 20, relativeTo: .body)).lineLimit(1)
                        }
                        Spacer(minLength: 0)
                        if selected { Image(systemName: "checkmark.circle.fill") }
                    }
                    .padding(10)
                    .background(EPStyle.green.opacity(selected ? 0.12 : 0), in: RoundedRectangle(cornerRadius: 10))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(font.name)
                .accessibilityAddTraits(selected ? .isSelected : [])
                Divider()
            }
        }
        .task { installed = EPInstalledFont.available(for: title) }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.font], allowsMultipleSelection: true) { result in
            do {
                let urls = try result.get()
                var added = 0
                for url in urls {
                    do {
                        try EPFontFiles.add(url)
                        added += 1
                    } catch { continue }
                }
                installed = EPInstalledFont.available(for: title)
                query = ""
                chineseOnly = false
                importStatus = String(localized: "已匯入 \(added) 個檔案，\(urls.count - added) 個重複或無法使用。", bundle: EPInterfaceLanguage.bundle)
            } catch {
                importStatus = error.localizedDescription
            }
        }
    }
}

struct EPTypeControls: View {
    @Binding var design: EPCardDesign
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            EPSectionTitle(title: String(localized: "讓字句，也有自己的語氣", bundle: EPInterfaceLanguage.bundle))
            Toggle(String(localized: "標題與說明置中", bundle: EPInterfaceLanguage.bundle), isOn: $design.centered)
            TextField(String(localized: "卡片短句，例如：願你今天也被溫柔接住", bundle: EPInterfaceLanguage.bundle), text: $design.caption, axis: .vertical)
                .lineLimit(2...3).textFieldStyle(.roundedBorder)
                .onChange(of: design.caption) { _, value in
                    if value.count > 60 { design.caption = String(value.prefix(60)) }
                }
            Text("\(design.caption.count) / 60").font(.caption2).foregroundStyle(EPStyle.muted)
            Toggle(String(localized: "顯示日期", bundle: EPInterfaceLanguage.bundle), isOn: $design.showDate)
            Toggle(String(localized: "顯示地點", bundle: EPInterfaceLanguage.bundle), isOn: $design.showPlace)
            Toggle(String(localized: "正反面顯示聲音波形", bundle: EPInterfaceLanguage.bundle), isOn: $design.showWaveform)
            Toggle(String(localized: "背面加上信紙橫線", bundle: EPInterfaceLanguage.bundle), isOn: $design.ruledBack)
        }.tint(EPStyle.green)
    }
}

struct EPPhotoControls: View {
    private func crop(_ axis: WritableKeyPath<EPCardDesign, Double>) -> Binding<Double> {
        Binding(get: { design[keyPath: axis] }, set: { value in
            var updated = design
            updated.photoZoom = max(1.25, updated.photoZoom ?? 1)
            updated[keyPath: axis] = value
            design = updated
        })
    }

    @Binding var design: EPCardDesign
    let imageURL: URL?
    @Binding var notice: String?
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            EPSectionTitle(title: String(localized: "替畫面調一點光", bundle: EPInterfaceLanguage.bundle), subtitle: String(localized: "可拖曳畫布上的照片調整取景，原始照片會保留。", bundle: EPInterfaceLanguage.bundle))
            EPPhotoFramePicker(selection: $design.photoFrame, imageURL: imageURL)
            Picker(String(localized: "照片濾鏡", bundle: EPInterfaceLanguage.bundle), selection: $design.filter) {
                ForEach(EPPhotoFilter.allCases) { filter in Text(filter.title).tag(filter) }
            }.pickerStyle(.menu)
            Button(String(localized: "依照片自動配色", bundle: EPInterfaceLanguage.bundle), systemImage: "paintpalette") {
                do { design.applyPalette(try EPPhotoPalette.match(url: imageURL)); notice = String(localized: "已依照片的色彩選擇最接近的配色。", bundle: EPInterfaceLanguage.bundle) }
                catch { notice = error.localizedDescription }
            }.buttonStyle(.bordered).disabled(imageURL == nil)
            Text("照片縮放 · \(Double(design.photoZoom ?? 1), format: .percent.precision(.fractionLength(0)))")
            Slider(value: Binding(get: { design.photoZoom ?? 1 }, set: { design.photoZoom = $0 }), in: 1...4)
                .accessibilityLabel(String(localized: "照片縮放", bundle: EPInterfaceLanguage.bundle))
            Text(String(localized: "左右取景", bundle: EPInterfaceLanguage.bundle)).font(.subheadline)
            Slider(value: crop(\.photoX), in: -1...1).accessibilityLabel(String(localized: "照片左右取景", bundle: EPInterfaceLanguage.bundle))
            Text(String(localized: "上下取景", bundle: EPInterfaceLanguage.bundle)).font(.subheadline)
            Slider(value: crop(\.photoY), in: -1...1).accessibilityLabel(String(localized: "照片上下取景", bundle: EPInterfaceLanguage.bundle))
            Text(String(localized: "照片會等比例填滿相框，超出邊緣的部分會裁切。拖曳可調整取景。", bundle: EPInterfaceLanguage.bundle))
                .font(.caption).foregroundStyle(EPStyle.muted)
            Button(String(localized: "自動填滿並置中", bundle: EPInterfaceLanguage.bundle), systemImage: "viewfinder") { design.photoX = 0; design.photoY = 0; design.photoZoom = nil }
                .buttonStyle(.bordered)
        }.tint(EPStyle.green)
    }
}

private struct EPPhotoFramePicker: View {
    @Binding var selection: EPPhotoFrame?
    let imageURL: URL?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(String(localized: "照片外框", bundle: EPInterfaceLanguage.bundle)).font(.headline)
            ScrollView(.horizontal) {
                HStack(spacing: 10) {
                    ForEach(EPPhotoFrame.allCases) { frame in
                        let selected = (selection ?? .plain) == frame
                        Button {
                            selection = frame == .plain ? nil : frame
                        } label: {
                            VStack(spacing: 6) {
                                ZStack {
                                    if let imageURL {
                                        EPPhoto(url: imageURL, template: .voyage)
                                    } else {
                                        LinearGradient(colors: [Color(epHex: "94BABE"), Color(epHex: "385950")], startPoint: .topLeading, endPoint: .bottomTrailing)
                                    }
                                }
                                .frame(width: 76, height: 54)
                                .overlay { EPPhotoFrameArt(style: frame) }
                                .padding(4)
                                .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(selected ? EPStyle.green : EPStyle.line, lineWidth: selected ? 2 : 1))
                                Text(frame.title).font(.caption)
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(frame.title)
                        .accessibilityAddTraits(selected ? .isSelected : [])
                    }
                }
            }
            Text(String(localized: "所有照片共用外框，尺寸和取景保持不變。", bundle: EPInterfaceLanguage.bundle)).font(.caption).foregroundStyle(EPStyle.muted)
        }
    }
}

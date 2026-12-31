import SwiftUI

struct EPInlineTrimPanel: View {
    let card: EPCard
    let store: EPStore
    let audio: EPAudio
    let save: (String, URL, EPRecordingInspection) -> Void
    let cancel: () -> Void
    @State private var start = 0.0
    @State private var end = 1.0
    @State private var gain = 1.0
    @State private var gate = false
    @State private var fade = false
    @Binding var working: Bool
    @State private var error: String?
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label(String(localized: "裁切聲音", bundle: EPInterfaceLanguage.bundle), systemImage: "scissors").font(.headline)
            Text(String(localized: "起點 \(EPTime.string(start))", bundle: EPInterfaceLanguage.bundle))
            Slider(value: $start, in: 0...max(0.01, end - 1)).accessibilityLabel(String(localized: "聲音裁切起點", bundle: EPInterfaceLanguage.bundle))
            Text(String(localized: "終點 \(EPTime.string(end))", bundle: EPInterfaceLanguage.bundle))
            Slider(value: $end, in: min(card.duration, start + 1)...max(start + 1, card.duration))
                .accessibilityLabel(String(localized: "聲音裁切終點", bundle: EPInterfaceLanguage.bundle))
            LabeledContent(epText("音量", "Volume"), value: gain.formatted(.percent.precision(.fractionLength(0))))
            Slider(value: $gain, in: 0.25...2, step: 0.05).accessibilityLabel(epText("音量", "Volume"))
            Toggle(epText("降低安靜段落的底噪", "Soften noise in quiet passages"), isOn: $gate)
            Toggle(epText("淡入淡出", "Fade in and out"), isOn: $fade)
            Text(String(localized: "保留 \(EPTime.string(end - start))；原始收藏不會被改寫。", bundle: EPInterfaceLanguage.bundle)).font(.caption)
            if let error { Text(error).foregroundStyle(.red).font(.caption) }
            HStack {
                Button(working ? String(localized: "正在裁切…", bundle: EPInterfaceLanguage.bundle) : String(localized: "套用裁切", bundle: EPInterfaceLanguage.bundle)) {
                    guard !working, let original = card.audioFile else { return }
                    working = true
                    Task {
                        defer { working = false }
                        do {
                            guard let source = store.fileURL(original) else { return }
                            let destination = store.newMediaURL(extension: "m4a")
                            audio.stopPlayback()
                            let result = try await EPSoundEdit.render(source: source, destination: destination,
                                start: start, end: end, gain: gain, gate: gate, fade: fade)
                            save(original, destination, result)
                        } catch { self.error = error.localizedDescription }
                    }
                }.buttonStyle(.borderedProminent).disabled(working || end - start < 1)
                Button(String(localized: "取消裁切", bundle: EPInterfaceLanguage.bundle), action: cancel).buttonStyle(.bordered).disabled(working)
            }
        }.epPanel().disabled(working).onAppear { end = card.duration }
    }
}

struct EPInlineDesignActions: View {
    @Binding var card: EPCard
    let library: EPDesignLibrary
    @Binding var notice: String?
    @State private var saving = false
    @State private var resetting = false
    @State private var name = ""
    private func apply(_ template: EPTemplate) {
        var design = EPCardDesign.preset(for: template)
        var options = design.studioOptions
        options.layers = card.cardDesign.studioOptions.layers
        design.studio = options
        card.template = template
        card.design = design
    }
    var body: some View {
        DisclosureGroup(String(localized: "設計操作與自訂模板", bundle: EPInterfaceLanguage.bundle)) {
            VStack(alignment: .leading, spacing: 14) {
                Button(String(localized: "隨機搭配", bundle: EPInterfaceLanguage.bundle), systemImage: "shuffle") {
                    card.applyTemplate(EPTemplate.legacyCovers.randomElement() ?? .london)
                }
                Button(String(localized: "保存為我的模板", bundle: EPInterfaceLanguage.bundle), systemImage: "square.and.arrow.down") { saving.toggle(); resetting = false }
                Button(String(localized: "還原此模板設計", bundle: EPInterfaceLanguage.bundle), systemImage: "arrow.counterclockwise") { resetting.toggle(); saving = false }
                if saving {
                    TextField(String(localized: "模板名稱（最多40字）", bundle: EPInterfaceLanguage.bundle), text: $name).textFieldStyle(.roundedBorder)
                        .onChange(of: name) { _, value in if value.count > 40 { name = String(value.prefix(40)) } }
                    HStack {
                        Button(String(localized: "保存模板", bundle: EPInterfaceLanguage.bundle)) {
                            do {
                                try library.save(name: name, card: card)
                                name = ""; saving = false; notice = String(localized: "模板已存於這部裝置。", bundle: EPInterfaceLanguage.bundle)
                            } catch { notice = error.localizedDescription }
                        }.buttonStyle(.borderedProminent)
                        Button(String(localized: "取消命名", bundle: EPInterfaceLanguage.bundle)) { saving = false }.buttonStyle(.bordered)
                    }
                }
                if resetting {
                    Text(String(localized: "還原配色、字體與裝飾；照片、文字與自訂圖層會保留。", bundle: EPInterfaceLanguage.bundle)).font(.caption)
                    HStack {
                        Button(String(localized: "確認還原", bundle: EPInterfaceLanguage.bundle)) { apply(card.template); resetting = false }
                            .buttonStyle(.borderedProminent)
                        Button(String(localized: "保留目前設計", bundle: EPInterfaceLanguage.bundle)) { resetting = false }.buttonStyle(.bordered)
                    }
                }
            }.padding(.top, 10).buttonStyle(.bordered)
        }
    }
}


struct EPInlineColorPicker: View {
    let title: String
    @Binding var selection: Color
    @State private var hex = ""
    @State private var error: String?
    private let swatches = ["314D40","F6F1E7","FFFFFF","1B2421","B66B60","D6B98C","537B8D","8CA5B5","637B70","E36C77","466DA5","F2B84B","8A4151","A0B197","C7B49B","9583B0"]
    private var components: [Double] {
        let number = UInt64(EPArtColor.hex(selection), radix: 16) ?? 0
        return [Double((number >> 16) & 255), Double((number >> 8) & 255), Double(number & 255)]
    }
    private func channel(_ index: Int) -> Binding<Double> {
        Binding(get: { components[index] }, set: { value in
            var rgb = components; rgb[index] = value.rounded()
            selection = Color(red: rgb[0] / 255, green: rgb[1] / 255, blue: rgb[2] / 255)
        })
    }
    var body: some View {
        DisclosureGroup {
            VStack(alignment: .leading, spacing: 12) {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 32))], spacing: 8) {
                    ForEach(swatches, id: \.self) { value in
                        Button { selection = Color(epHex: value) } label: {
                            RoundedRectangle(cornerRadius: 5).fill(Color(epHex: value))
                                .frame(height: 32)
                                .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(EPStyle.line))
                                .overlay {
                                    if EPArtColor.hex(selection) == value {
                                        Image(systemName: "checkmark").foregroundStyle(value == "FFFFFF" || value == "F6F1E7" ? .black : .white)
                                    }
                                }
                        }.buttonStyle(.plain).accessibilityLabel(String(localized: "色碼 \(value)", bundle: EPInterfaceLanguage.bundle))
                    }
                }
                HStack {
                    Text("#").foregroundStyle(EPStyle.muted)
                    TextField(String(localized: "六碼色碼", bundle: EPInterfaceLanguage.bundle), text: $hex).textFieldStyle(.roundedBorder)
                        .autocorrectionDisabled()
                        .onSubmit { apply() }
                    Button(String(localized: "套用", bundle: EPInterfaceLanguage.bundle)) { apply() }.buttonStyle(.bordered)
                }
                ForEach(0..<3, id: \.self) { index in
                    HStack {
                        Text([String(localized: "紅", bundle: EPInterfaceLanguage.bundle), String(localized: "綠", bundle: EPInterfaceLanguage.bundle), String(localized: "藍", bundle: EPInterfaceLanguage.bundle)][index]).font(.caption)
                        Slider(value: channel(index), in: 0...255, step: 1)
                            .accessibilityLabel([String(localized: "紅色強度", bundle: EPInterfaceLanguage.bundle), String(localized: "綠色強度", bundle: EPInterfaceLanguage.bundle), String(localized: "藍色強度", bundle: EPInterfaceLanguage.bundle)][index])
                        Text("\(Int(components[index]))").font(.caption.monospacedDigit()).frame(minWidth: 28)
                    }
                }
                if let error { Text(error).font(.caption).foregroundStyle(.red) }
            }.padding(.top, 10)
        } label: {
            HStack {
                Text(title)
                Spacer()
                RoundedRectangle(cornerRadius: 5).fill(selection).frame(width: 30, height: 24)
                    .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(EPStyle.line))
            }
        }
        .onAppear { hex = EPArtColor.hex(selection) }
        .onChange(of: selection) { _, value in hex = EPArtColor.hex(value); error = nil }
    }
    private func apply() {
        let value = hex.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: "#", with: "").uppercased()
        guard value.range(of: "^[0-9A-F]{6}$", options: .regularExpression) != nil else {
            error = String(localized: "請輸入六碼色碼，例如 314D40。", bundle: EPInterfaceLanguage.bundle); return
        }
        selection = Color(epHex: value); hex = value; error = nil
    }
}


struct EPWorkspaceStages: View {
    let selection: EPWorkspaceStep
    let select: (EPWorkspaceStep) -> Void

    var body: some View {
        HStack(spacing: 0) {
            ForEach(EPWorkspaceStage.allCases, id: \.self) { stage in
                let active = selection.stage == stage
                Button { select(stage.destination) } label: {
                    HStack(spacing: 7) {
                        Text("\(stage.rawValue + 1)").font(.caption.monospaced())
                            .frame(width: 22, height: 22)
                            .background(active ? EPStyle.green : EPStyle.line, in: Circle())
                            .foregroundStyle(active ? EPStyle.paper : EPStyle.ink)
                        Text(stage.title).font(.subheadline.weight(.medium))
                    }.frame(maxWidth: .infinity, minHeight: 48)
                        .foregroundStyle(active ? EPStyle.green : EPStyle.muted)
                }.buttonStyle(.plain).accessibilityIdentifier("workspaceStage\(stage.rawValue)")
                    .accessibilityAddTraits(active ? .isSelected : [])
            }
        }.background(EPStyle.paper)
    }
}

struct EPContentTabs: View {
    let guideTarget: EPWorkspaceStep?
    let selection: EPWorkspaceStep
    let select: (EPWorkspaceStep) -> Void
    var body: some View {
        HStack(spacing: 10) {
            ForEach([EPWorkspaceStep.photos, .sound, .writing], id: \.self) { step in
                Button { select(step) } label: {
                    Text(step == .photos ? String(localized: "照片", bundle: EPInterfaceLanguage.bundle) : step == .sound ? String(localized: "聲音", bundle: EPInterfaceLanguage.bundle) : String(localized: "文字", bundle: EPInterfaceLanguage.bundle)).font(.subheadline)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .foregroundStyle(selection == step ? EPStyle.green : EPStyle.muted)
                        .overlay(alignment: .bottom) {
                            Rectangle().fill(selection == step ? EPStyle.green : .clear).frame(height: 2)
                        }
                }.buttonStyle(.plain).guideHighlight(guideTarget == step)
                    .accessibilityIdentifier("contentTab\(step.rawValue)")
                    .accessibilityAddTraits(selection == step ? .isSelected : [])
            }
        }
    }
}

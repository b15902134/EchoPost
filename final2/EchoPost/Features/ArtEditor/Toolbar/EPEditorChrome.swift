import SwiftUI
import PhotosUI

struct EPEditorHeader: View {
    @Binding var card: EPCard
    @Bindable var session: EPEditorSession
    var body: some View {
        HStack(spacing:12) {
            VStack(alignment:.leading,spacing:3) {
                Text(card.title.isEmpty ? String(localized: "未命名的明信片", bundle: EPInterfaceLanguage.bundle) : card.title).font(.subheadline.weight(.semibold)).lineLimit(1)
                Text(session.saveLabel).font(.caption2).foregroundStyle(session.saveError == nil ? EPStyle.muted : .red)
            }
            Spacer()
            Menu {
                ForEach(session.past.indices.reversed(), id: \.self) { index in
                    let snapshot = session.past[index]
                    Button("\(index + 1) · \(snapshot.template.title) · \(snapshot.cardDesign.studioOptions.layers.count) " + epText("層", "layers")) {
                        var current = card
                        while session.past.count > index, let previous = session.undo(current: current) { current = previous }
                        card = current
                    }
                }
            } label: { Label(epText("編輯歷史", "Edit history"), systemImage: "clock.arrow.circlepath") }
                .disabled(session.past.isEmpty)
            Button(session.inspectorVisible ? String(localized: "收合工具", bundle: EPInterfaceLanguage.bundle) : String(localized: "展開工具", bundle: EPInterfaceLanguage.bundle), systemImage: session.inspectorVisible ? "arrow.up.left.and.arrow.down.right" : "arrow.down.right.and.arrow.up.left") {
                session.inspectorVisible.toggle()
            }
            Button(String(localized: "復原", bundle: EPInterfaceLanguage.bundle),systemImage:"arrow.uturn.backward") {
                if let value = session.undo(current:card) { card = value }
            }.disabled(session.past.isEmpty).accessibilityValue(String(session.past.count)).keyboardShortcut("z",modifiers:.command)
            Button(String(localized: "重做", bundle: EPInterfaceLanguage.bundle),systemImage:"arrow.uturn.forward") {
                if let value = session.redo(current:card) { card = value }
            }.disabled(session.future.isEmpty).accessibilityValue(String(session.future.count)).keyboardShortcut("z",modifiers:[.command,.shift])
        }.labelStyle(.iconOnly).buttonStyle(.bordered).padding(.horizontal,16).padding(.vertical,8)
    }
}
struct EPEditorViewportBar: View {
    let photoCount: Int
    init(session: EPEditorSession, photoCount: Int) {
        self.session = session
        self.photoCount = photoCount
    }
    @Bindable var session: EPEditorSession
    var body: some View {
        HStack(spacing: 8) {
            Button(session.showBack ? String(localized: "翻回正面", bundle: EPInterfaceLanguage.bundle) : String(localized: "翻到背面", bundle: EPInterfaceLanguage.bundle), systemImage: "arrow.triangle.2.circlepath") {
                session.showBack.toggle()
            }
            .font(.subheadline)
            .buttonStyle(.bordered)
            .fixedSize()
            .padding(.leading, 12)
            ScrollView(.horizontal) {
                HStack(spacing: 10) {
                    if photoCount > 1 && !session.showBack {
                        Menu {
                            ForEach(0..<photoCount, id: \.self) { index in
                                Button(String(localized: "照片 \(index + 1)", bundle: EPInterfaceLanguage.bundle)) {
                                    session.albumPage = index
                                    session.open(.adjust)
                                    session.adjustSection = "照片"
                                }
                            }
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "photo.stack")
                                Text("\(session.albumPage + 1)/\(photoCount)").monospacedDigit()
                            }
                        }.accessibilityLabel(String(localized: "切換相簿照片", bundle: EPInterfaceLanguage.bundle))
                    }
                    Spacer(minLength:4)
                    Button(String(localized: "縮小", bundle: EPInterfaceLanguage.bundle),systemImage:"minus.magnifyingglass") { session.viewport.zoom(session.viewport.scale-0.1) }
                    Text("\(Int(session.viewport.scale*100))%").font(.caption.monospacedDigit()).frame(minWidth:40)
                    Button(String(localized: "放大", bundle: EPInterfaceLanguage.bundle),systemImage:"plus.magnifyingglass") { session.viewport.zoom(session.viewport.scale+0.1) }
                    Button(session.panning ? String(localized: "結束平移", bundle: EPInterfaceLanguage.bundle) : String(localized: "平移畫布", bundle: EPInterfaceLanguage.bundle),systemImage:session.panning ? "hand.draw.fill" : "hand.draw") { session.panning.toggle() }
                        .tint(session.panning ? EPStyle.rust : EPStyle.green)
                    Button(String(localized: "適合畫布", bundle: EPInterfaceLanguage.bundle),systemImage:"arrow.counterclockwise") { session.viewport.reset(); session.panning = false }
                }.labelStyle(.iconOnly).buttonStyle(.plain).padding(.horizontal,14).frame(minHeight:44)
            }.scrollIndicators(.hidden)
        }
            .onChange(of: session.showBack) { _, back in
                if back { session.selectedLayer = nil }
            }
    }
}

struct EPEditorToolBar: View {
    var vertical = false
    @Bindable var session: EPEditorSession
    var body: some View {
        let layout = vertical ? AnyLayout(VStackLayout(spacing: 6)) : AnyLayout(HStackLayout(spacing: 0))
        layout {
            ForEach(EPEditorTool.allCases) { tool in
                Button {
                    if session.inspectorVisible && session.tool == tool {
                        session.inspectorVisible = false
                    } else {
                        session.open(tool)
                    }
                } label: {
                    VStack(spacing:5) { Image(systemName:tool.symbol).font(.system(size:18)); Text(epText(tool.rawValue, tool.id == "模板" ? "Templates" : tool.id == "新增" ? "Add" : tool.id == "圖層" ? "Layers" : EPInterfaceLabel.title(tool.rawValue))).font(.caption2) }
                        .frame(maxWidth:.infinity,minHeight:52)
                        .foregroundStyle(session.inspectorVisible && session.tool == tool ? EPStyle.green : EPStyle.muted)
                        .background(session.inspectorVisible && session.tool == tool ? EPStyle.green.opacity(0.08) : .clear)
                }.keyboardShortcut(KeyEquivalent(Character(String((EPEditorTool.allCases.firstIndex(of: tool) ?? 0) + 1))), modifiers: .command)
                    .buttonStyle(.plain).accessibilityIdentifier("editorTool\(tool.id)")
                    .accessibilityAddTraits(session.inspectorVisible && session.tool == tool ? .isSelected : [])
            }
        }.background(EPStyle.card)
    }
}

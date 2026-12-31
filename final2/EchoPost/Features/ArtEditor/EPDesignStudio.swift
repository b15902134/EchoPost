import SwiftUI
import PhotosUI

struct EPDesignStudio: View {
    @Binding var card: EPCard
    let imageURL: URL?
    @Bindable var session: EPEditorSession
    @State private var notice: String?
    @State private var panelFraction: CGFloat = 0.30
    @GestureState private var dragOffset: CGFloat = 0

    var body: some View {
        GeometryReader { geometry in
            let sideBySide = geometry.size.width >= 760 || (geometry.size.height < 460 && geometry.size.width >= 580)
            let short = geometry.size.height < 420
            VStack(spacing: 0) {
                if !short && (sideBySide || !session.inspectorVisible) {
                    EPEditorHeader(card: $card, session: session)
                        .background(EPStyle.paper).zIndex(1)
                    Divider()
                }
                if sideBySide {
                    HStack(spacing:0) {
                        if geometry.size.width >= 760 {
                            ScrollView { EPEditorToolBar(vertical: true, session: session) }.frame(width: 86)
                            Divider()
                        }
                        VStack(spacing:0) {
                            EPEditorCanvas(card:$card,imageURL:imageURL,session:session)
                            EPEditorViewportBar(session: session, photoCount: 1 + (card.albumPhotos?.count ?? 0))
                            if geometry.size.width < 760 { EPEditorToolBar(session:session) }
                        }
                        if session.inspectorVisible {
                            Divider()
                            EPEditorInspector(card:$card,imageURL:imageURL,session:session,notice:$notice)
                                .frame(width: 330)
                        }
                    }
                } else {
                    GeometryReader { area in
                        let height = max(1, area.size.height)
                        let limit = max(0, height - (short ? 105 : 210))
                        let minimum = min(limit, short ? 95 : 135)
                        let panel = min(limit, max(minimum, height * panelFraction - dragOffset))
                        VStack(spacing: 0) {
                            EPEditorCanvas(card: $card, imageURL: imageURL, session: session)
                            if !short || !session.inspectorVisible {
                                EPEditorViewportBar(session: session, photoCount: 1 + (card.albumPhotos?.count ?? 0))
                                    .frame(height: 44)
                            }
                            if session.inspectorVisible {
                                Capsule()
                                    .fill(EPStyle.muted.opacity(0.6))
                                    .frame(width: 44, height: 4)
                                    .frame(maxWidth: .infinity, minHeight: 44)
                                    .background(EPStyle.card)
                                    .contentShape(Rectangle())
                                    .gesture(DragGesture(minimumDistance: 3, coordinateSpace: .global)
                                        .updating($dragOffset) { value, state, _ in
                                            state = value.translation.height
                                        }
                                        .onEnded { value in
                                            let target = height * panelFraction - value.translation.height
                                            if target < minimum - 40 {
                                                session.inspectorVisible = false
                                            } else {
                                                panelFraction = min(limit, max(minimum, target)) / height
                                            }
                                        })
                                    .accessibilityLabel(String(localized: "工具面板高度", bundle: EPInterfaceLanguage.bundle))
                                    .accessibilityAdjustableAction { direction in
                                        panelFraction = min(0.7, max(0.2, panelFraction + (direction == .increment ? 0.1 : -0.1)))
                                    }
                                    .overlay {
                                        HStack(spacing: 22) {
                                            Button(String(localized: "復原", bundle: EPInterfaceLanguage.bundle), systemImage: "arrow.uturn.backward") {
                                                if let previous = session.undo(current: card) { card = previous }
                                            }.disabled(session.past.isEmpty)
                                            Button(String(localized: "重做", bundle: EPInterfaceLanguage.bundle), systemImage: "arrow.uturn.forward") {
                                                if let next = session.redo(current: card) { card = next }
                                            }.disabled(session.future.isEmpty)
                                            Spacer()
                                            Button(String(localized: "收合工具", bundle: EPInterfaceLanguage.bundle), systemImage: "chevron.down") {
                                                session.inspectorVisible = false
                                            }
                                        }
                                        .labelStyle(.iconOnly)
                                        .buttonStyle(.borderless)
                                        .padding(.horizontal, 12)
                                    }
                                EPEditorInspector(card: $card, imageURL: imageURL, session: session, notice: $notice)
                                    .frame(height: panel)
                            }
                        }
                    }
                    EPEditorToolBar(session: session)
                }
            }
            .onAppear {
                guard !session.hasOpenedStudio else { return }
                session.hasOpenedStudio = true
                if !sideBySide && session.selection == .none {
                    session.inspectorVisible = false
                }
            }
        }
        .onChange(of: card.albumPhotos?.count ?? 0) { _, count in
            session.albumPage = min(session.albumPage, count)
        }
        .onChange(of: card.cardDesign.studioOptions.layers.map(\.id)) { _, ids in
            if let id = session.selectedLayer, !ids.contains(id) { session.selectedLayer = nil }
        }
        .background(EPStyle.paper).tint(EPStyle.green)
    }
}

#Preview("Design Studio 2.0") {
    @Previewable @State var card = EPCard(title: "想把今天的海寄給你", message: "有些距離，可以用一段聲音拉近。", sender: "小安", recipient: "遠方的你", place: "海邊", duration: 30, waveform: (0..<60).map { 0.12 + 0.7 * abs(sin(Double($0) * 0.23)) })
    @Previewable @State var session = EPEditorSession()
    EPDesignStudio(card: $card, imageURL: nil, session: session).frame(height: 720).background(EPStyle.paper)
}

#Preview("圖層編輯") {
    @Previewable @State var card = EPCard(title: "海邊的午後")
    @Previewable @State var session = EPEditorSession()
    EPDesignStudio(card: $card, imageURL: nil, session: session)
        .frame(width: 375, height: 560)
        .onAppear {
            guard card.cardDesign.studioOptions.layers.isEmpty else { return }
            var layer = EPDesignLayer()
            layer.kind = .text
            layer.text = "海邊的午後"
            var design = card.cardDesign
            var options = design.studioOptions
            options.layers = [layer]
            design.studio = options
            card.design = design
            session.selectedLayer = layer.id
        }
}

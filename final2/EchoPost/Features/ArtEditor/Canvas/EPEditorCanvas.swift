import SwiftUI
import PhotosUI

struct EPEditorCanvas: View {
    @Binding var card: EPCard
    let imageURL: URL?
    @Bindable var session: EPEditorSession
    @State private var measured = CGSize(width:360,height:500)
    @State private var cropStart: CGPoint?
    @State private var panStart: CGPoint?
    @State private var zoomStart: Double?
    private var albumImage: EPExportPhoto? {
        guard session.albumPage > 0, let photos = card.albumPhotos,
              photos.indices.contains(session.albumPage - 1) else { return nil }
        return EPExportPhoto.albumImage(photos[session.albumPage - 1])
    }
    private var design: Binding<EPCardDesign> {
        Binding(get:{card.cardDesign},set:{card.design=$0})
    }
    var body: some View {
        GeometryReader { geometry in
            let width = min(420,max(220,geometry.size.width-36))
            let fit = min((geometry.size.width-28)/max(1,measured.width),(geometry.size.height-20)/max(1,measured.height))
            let canvasScale = max(0.05, fit) * CGFloat(session.viewport.scale)
            ZStack {
                EPStyle.line.opacity(0.3)
                    .frame(width: geometry.size.width, height: geometry.size.height)
                    .contentShape(Rectangle()).onTapGesture {
                    guard !session.showBack else { return }
                    session.open(.color)
                    session.selection = .background
                }
                EPPostcardSides(card: card, back: session.showBack) {
                    EPPostcardFront(card: card.displayingPhoto(session.albumPage), imageURL: imageURL)
                        .environment(\.epExportPhoto, albumImage)
                        .environment(\.epHideDesignLayers,true)
                        .gesture(DragGesture(minimumDistance: 5)
                            .onChanged { value in
                                guard imageURL != nil || albumImage != nil, !session.panning else { return }
                                var current = card.displayingPhoto(session.albumPage).cardDesign
                                if cropStart == nil {
                                    current.photoZoom = max(1.25, current.photoZoom ?? 1)
                                    cropStart = CGPoint(x: current.photoX, y: current.photoY)
                                }
                                guard let origin = cropStart else { return }
                                current.photoX = max(-1, min(1, origin.x - 6 * value.translation.width / max(1, measured.width)))
                                current.photoY = max(-1, min(1, origin.y - 6 * value.translation.height / max(1, measured.height)))
                                card.updatePhotoDesign(current, page: session.albumPage)
                            }
                            .onEnded { _ in cropStart = nil })
                        .onTapGesture {
                            session.open(.adjust)
                            session.selection = .photo
                            session.adjustSection = "照片"
                        }
                        .overlay {
                            EPInteractiveLayers(design: design, selection: $session.selectedLayer, canvasScale: canvasScale) {
                                session.inspectorVisible = true
                            }
                                .allowsHitTesting(!session.panning)
                        }
                }
                .dynamicTypeSize(.large)
                .frame(width:width).fixedSize(horizontal:false,vertical:true)
                .onGeometryChange(for:CGSize.self) { $0.size } action: { measured = $0 }
                .scaleEffect(canvasScale)
                .environment(\.epEditorSession, session)
                .offset(x:session.viewport.x,y:session.viewport.y)
                .allowsHitTesting(!session.panning)
            }
            .frame(width:geometry.size.width,height:geometry.size.height)
            .clipped()
            .contentShape(Rectangle())
            .gesture(DragGesture().onChanged { value in
                guard session.panning else { return }
                if panStart == nil { panStart = CGPoint(x:session.viewport.x,y:session.viewport.y) }
                session.viewport.pan(x:(panStart?.x ?? 0)+value.translation.width,y:(panStart?.y ?? 0)+value.translation.height)
            }.onEnded { _ in panStart = nil },including:session.panning ? .all : .subviews)
            .simultaneousGesture(MagnifyGesture().onChanged { value in
                guard session.panning || (session.selectedLayer == nil && card.cardDesign.studioOptions.layers.allSatisfy(\.hidden)) else { return }
                if zoomStart == nil { zoomStart = session.viewport.scale }
                session.viewport.zoom((zoomStart ?? 1)*value.magnification)
            }.onEnded { _ in zoomStart = nil },including: .all)
        }.contentShape(Rectangle()).clipped().accessibilityIdentifier("editorCanvas")
    }
}

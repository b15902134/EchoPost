import SwiftUI

struct EPInteractiveLayers: View {
    @Binding var design: EPCardDesign
    @Binding var selection: String?
    let canvasScale: CGFloat
    let showInspector: () -> Void
    @State private var dragStart: EPDesignLayer?
    @State private var scaleStart: Double?
    @State private var angleStart: Double?
    @State private var handleStart: EPDesignLayer?

    var body: some View {
        GeometryReader { geometry in
            ForEach(design.studioOptions.layers) { layer in
                if !layer.hidden {
                    EPLayerContent(layer: layer, design: design)
                        .scaleEffect(x: layer.mirrored == true ? -1 : 1, y: 1)
                        .frame(width: geometry.size.width * layer.width)
                        .opacity(layer.opacity)
                        .contentShape(Rectangle())
                        .overlay {
                            if selection == layer.id {
                                RoundedRectangle(cornerRadius: 4)
                                    .strokeBorder(layer.locked ? EPStyle.muted : EPStyle.green, lineWidth: 1.5 / (layer.scale * canvasScale))
                                    .allowsHitTesting(false)
                            }
                        }
                        .scaleEffect(layer.scale).rotationEffect(.degrees(layer.rotation))
                        .position(x: geometry.size.width * layer.x, y: geometry.size.height * layer.y)
                        .onTapGesture { selection = layer.id; showInspector() }
                        .gesture(DragGesture(minimumDistance: 4)
                            .onChanged { value in
                                guard !layer.locked else { return }
                                selection = layer.id
                                if dragStart?.id != layer.id { dragStart = layer }
                                guard let start = dragStart else { return }
                                change(layer.id) {
                                    $0.x = snap(start.x + value.translation.width / max(1, geometry.size.width))
                                    $0.y = snap(start.y + value.translation.height / max(1, geometry.size.height))
                                }
                            }
                            .onEnded { _ in dragStart = nil })
                        .simultaneousGesture(MagnifyGesture()
                            .onChanged { value in
                                guard !layer.locked else { return }
                                if scaleStart == nil { selection = layer.id; scaleStart = layer.scale }
                                change(layer.id) { $0.scale = min(2.5, max(0.3, (scaleStart ?? 1) * value.magnification)) }
                            }.onEnded { _ in scaleStart = nil })
                        .simultaneousGesture(RotateGesture()
                            .onChanged { value in
                                guard !layer.locked else { return }
                                if angleStart == nil { selection = layer.id; angleStart = layer.rotation }
                                change(layer.id) { $0.rotation = min(180, max(-180, (angleStart ?? 0) + value.rotation.degrees)) }
                            }.onEnded { _ in angleStart = nil })
                        .accessibilityLabel(layer.editorTitle)
                        .accessibilityHint(String(localized: "可使用下方圖層控制調整位置、大小與角度", bundle: EPInterfaceLanguage.bundle))
                        .accessibilityAddTraits(.isButton)
                        .accessibilityAction { selection = layer.id; showInspector() }
                        .accessibilityAction(named: Text(String(localized: "向左移動", bundle: EPInterfaceLanguage.bundle))) { guard !layer.locked else { return }; change(layer.id) { $0.x = max(0.03, $0.x - 0.05) } }
                        .accessibilityAction(named: Text(String(localized: "向右移動", bundle: EPInterfaceLanguage.bundle))) { guard !layer.locked else { return }; change(layer.id) { $0.x = min(0.97, $0.x + 0.05) } }
                }
            }
            if let layer = design.studioOptions.layers.first(where: { $0.id == selection && !$0.hidden && !$0.locked }) {
                let size = geometry.size
                let center = CGPoint(x: size.width * layer.x, y: size.height * layer.y)
                if dragStart != nil {
                    Path { path in
                        let guides = [0.05, 0.5, 0.95]
                        if guides.contains(layer.x) {
                            path.move(to: CGPoint(x: center.x, y: 0))
                            path.addLine(to: CGPoint(x: center.x, y: size.height))
                        }
                        if guides.contains(layer.y) {
                            path.move(to: CGPoint(x: 0, y: center.y))
                            path.addLine(to: CGPoint(x: size.width, y: center.y))
                        }
                    }
                    .stroke(EPStyle.rust, style: StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
                    .allowsHitTesting(false)
                } else {
                    handle(layer, center: center, size: size, rotating: false)
                    handle(layer, center: center, size: size, rotating: true)
                }
            }
        }
        .coordinateSpace(name: "layerCanvas")
        .clipped()
    }

    private func handle(_ layer: EPDesignLayer, center: CGPoint, size: CGSize, rotating: Bool) -> some View {
        let angle = layer.rotation * .pi / 180
        let unit = 1 / max(0.2, canvasScale)
        let radius = max(32 * unit, size.width * layer.width * layer.scale / 2) * (rotating ? -1 : 1)
        let x = min(size.width - 14 * unit, max(14 * unit, center.x + cos(angle) * radius))
        let y = min(size.height - 14 * unit, max(14 * unit, center.y + sin(angle) * radius))
        return Image(systemName: rotating ? "arrow.clockwise" : "arrow.left.and.right")
            .font(.system(size: 12 * unit, weight: .bold))
            .foregroundStyle(EPStyle.green)
            .frame(width: 23 * unit, height: 23 * unit)
            .background(.white, in: Circle())
            .overlay(Circle().stroke(EPStyle.green, lineWidth: 1.5 * unit))
            .frame(width: 44 * unit, height: 44 * unit)
            .contentShape(Circle())
            .gesture(DragGesture(minimumDistance: 1, coordinateSpace: .named("layerCanvas"))
                .onChanged { value in
                    if handleStart == nil { handleStart = layer }
                    guard let start = handleStart, start.id == layer.id else { return }
                    let dx = value.startLocation.x - center.x
                    let dy = value.startLocation.y - center.y
                    let endX = value.location.x - center.x
                    let endY = value.location.y - center.y
                    change(layer.id) { item in
                        if rotating {
                            let delta = atan2(endY, endX) - atan2(dy, dx)
                            let degrees = (start.rotation + delta * 180 / .pi).remainder(dividingBy: 360)
                            let nearest = (degrees / 45).rounded() * 45
                            item.rotation = abs(nearest - degrees) < 2 ? nearest : degrees
                        } else {
                            let ratio = hypot(endX, endY) / max(1, hypot(dx, dy))
                            item.scale = min(2.5, max(0.3, start.scale * ratio))
                        }
                    }
                }
                .onEnded { _ in handleStart = nil })
            .accessibilityLabel(rotating ? String(localized: "旋轉圖層", bundle: EPInterfaceLanguage.bundle) : String(localized: "縮放圖層", bundle: EPInterfaceLanguage.bundle))
            .accessibilityAdjustableAction { direction in
                let delta = direction == .increment ? 1.0 : -1.0
                change(layer.id) { item in
                    if rotating { item.rotation = min(180, max(-180, item.rotation + delta * 5)) }
                    else { item.scale = min(2.5, max(0.3, item.scale + delta * 0.1)) }
                }
            }
            .position(x: x, y: y)
    }

    private func snap(_ value: Double) -> Double {
        let bounded = min(0.97, max(0.03, value))
        for target in [0.05, 0.5, 0.95] where abs(bounded - target) < 0.025 { return target }
        return bounded
    }

    private func change(_ id: String, update: (inout EPDesignLayer) -> Void) {
        var value = design.studioOptions
        guard let index = value.layers.firstIndex(where: { $0.id == id }) else { return }
        var edited = value.layers[index]
        update(&edited)
        if edited.x != value.layers[index].x || edited.y != value.layers[index].y {
            value.moveLayer(index, x: edited.x, y: edited.y)
        } else { value.layers[index] = edited }
        design.studio = value
    }
}

#if os(iOS)
    import SwiftUI
    import PhotosUI
    import PencilKit
    import Vision
    import MapKit
    import ImageIO

    struct EPStudioExtras: View {
        let insert: (String) -> Void
        @Binding var notice: String?
        @State private var drawing = false
        @State private var source: PhotosPickerItem?
        @State private var busy = false
        @State private var outline = false
        @State private var fallback: UIImage?

        var body: some View {
            Button(epText("手寫與旅行路線", "Draw or trace a route"), systemImage: "pencil.tip") { drawing = true }
                .sheet(isPresented: $drawing) { EPInkPad(insert: insert) }
            PhotosPicker(selection: $source, matching: .images) {
                Label(epText("去背貼紙", "Cutout sticker"), systemImage: "person.crop.square")
            }.disabled(busy)
                .task(id: source) {
                    guard let source else { return }
                    busy = true
                    defer {
                        busy = false
                        self.source = nil
                    }
                    do {
                        guard let bytes = try await source.loadTransferable(type: Data.self) else {
                            throw EPFailure.message(epText("無法讀取照片", "Could not read photo"))
                        }
                        fallback = nil
                        let result: String
                        do { result = try await Self.cutout(bytes) } catch {
                            try Task.checkCancellation()
                            if let preview = UIImage(data: bytes),
                                let thumb = await preview.byPreparingThumbnail(
                                    ofSize: CGSize(width: 1024, height: 1024))
                            {
                                fallback = thumb
                            }
                            throw error
                        }
                        try Task.checkCancellation()
                        insert(result)
                    } catch {
                        if !Task.isCancelled {
                            notice = epText(
                                "自動去背未成功，可以手動描邊或換照片。",
                                "Automatic cutout failed. Trace the outline or choose another photo.")
                        }
                    }
                }
            if busy { ProgressView() }
            if let fallback {
                Button(epText("手動描邊去背", "Trace cutout"), systemImage: "lasso") { outline = true }
                    .sheet(isPresented: $outline) {
                        EPTraceCutout(image: fallback) { value in
                            insert(value)
                            self.fallback = nil
                            notice = nil
                        }
                    }
            }
        }

        @concurrent static func cutout(_ data: Data) async throws -> String {
            guard let source = CGImageSourceCreateWithData(data as CFData, nil),
                let image = CGImageSourceCreateThumbnailAtIndex(
                    source, 0,
                    [
                        kCGImageSourceCreateThumbnailFromImageAlways: true,
                        kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: 1200,
                    ] as CFDictionary)
            else { throw CocoaError(.fileReadCorruptFile) }
            let handler = VNImageRequestHandler(cgImage: image)
            let request = VNGenerateForegroundInstanceMaskRequest()
            try handler.perform([request])
            guard let result = request.results?.first else { throw CocoaError(.fileReadCorruptFile) }
            let buffer = try result.generateMaskedImage(
                ofInstances: result.allInstances, from: handler, croppedToInstancesExtent: true)
            let ci = CIImage(cvPixelBuffer: buffer)
            let context = CIContext()
            for width in [480, 320, 224, 160, 112] {
                let scale = min(1, CGFloat(width) / max(ci.extent.width, ci.extent.height))
                let small = ci.transformed(by: .init(scaleX: scale, y: scale))
                if let png = context.pngRepresentation(
                    of: small, format: .RGBA8, colorSpace: CGColorSpaceCreateDeviceRGB()), png.count <= 123000
                {
                    return png.base64EncodedString()
                }
            }
            throw CocoaError(.fileWriteOutOfSpace)
        }
    }

    struct EPTraceCutout: View {
        let image: UIImage
        let insert: (String) -> Void
        @State private var points: [CGPoint] = []
        @Environment(\.dismiss) private var dismiss
        @State private var invalid = false
        var body: some View {
            NavigationStack {
                VStack(spacing: 20) {
                    Text(epText("沿主體畫一圈，放開後自動封閉。", "Trace around the subject. Lift to close the outline."))
                    Image(uiImage: image).resizable().scaledToFit()
                        .overlay {
                            GeometryReader { proxy in
                                let size = proxy.size
                                Path { path in
                                    path.addLines(points.map { CGPoint(x: $0.x * size.width, y: $0.y * size.height) })
                                    if points.count > 2 { path.closeSubpath() }
                                }.stroke(.white, style: StrokeStyle(lineWidth: 3, dash: [6, 3])).shadow(radius: 2)
                                Color.clear.contentShape(Rectangle())
                                    .gesture(
                                        DragGesture(minimumDistance: 0).onChanged { value in
                                            if value.translation == .zero { points.removeAll() }
                                            points.append(
                                                CGPoint(
                                                    x: min(1, max(0, value.location.x / size.width)),
                                                    y: min(1, max(0, value.location.y / size.height))))
                                        })
                            }
                        }
                    if invalid { Text(epText("請圈選較大的區域。", "Trace a larger area.")) }
                    Button(epText("重畫", "Reset")) {
                        points = []
                        invalid = false
                    }
                }.padding()
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) { Button(epText("取消", "Cancel")) { dismiss() } }
                        ToolbarItem(placement: .confirmationAction) {
                            Button(epText("加入", "Add")) {
                                if let value = Self.encode(image, points: points) {
                                    insert(value)
                                    dismiss()
                                } else {
                                    invalid = true
                                }
                            }.disabled(points.count < 3)
                        }
                    }
            }
        }
        static func encode(_ image: UIImage, points: [CGPoint]) -> String? {
            let path = UIBezierPath()
            for (index, point) in points.enumerated() {
                let p = CGPoint(x: point.x * image.size.width, y: point.y * image.size.height)
                if index == 0 { path.move(to: p) } else { path.addLine(to: p) }
            }
            path.close()
            let bounds = path.bounds
            guard min(bounds.width, bounds.height) > 2 else { return nil }
            for size in [420, 280, 200, 150, 110] {
                let format = UIGraphicsImageRendererFormat()
                format.scale = CGFloat(size) / max(bounds.width, bounds.height)
                format.opaque = false
                let data = UIGraphicsImageRenderer(size: bounds.size, format: format).pngData { renderer in
                    renderer.cgContext.translateBy(x: -bounds.minX, y: -bounds.minY)
                    path.addClip()
                    image.draw(at: .zero)
                }
                if data.count <= 123000 { return data.base64EncodedString() }
            }
            return nil
        }
    }

    private struct EPInkSurface: UIViewRepresentable {
        let canvas: PKCanvasView
        func makeUIView(context: Context) -> PKCanvasView {
            canvas.isOpaque = false
            canvas.backgroundColor = .clear
            canvas.drawingPolicy = .anyInput
            canvas.isScrollEnabled = false
            canvas.overrideUserInterfaceStyle = .light
            return canvas
        }
        func updateUIView(_ uiView: PKCanvasView, context: Context) {}
    }

    private struct EPInkPad: View {
        let insert: (String) -> Void
        @Environment(\.dismiss) private var dismiss
        @State private var canvas = PKCanvasView()
        @State private var map = false
        @State private var trace = false
        @State private var color = Color.black
        @State private var width = CGFloat(5)
        @State private var error = false
        var body: some View {
            NavigationStack {
                ScrollView {
                    VStack(spacing: 16) {
                        Toggle(epText("地圖描線，只儲存筆跡", "Trace a map · save strokes only"), isOn: $map)
                        if map { Toggle(epText("開始描線", "Draw on map"), isOn: $trace) }
                        ZStack {
                            Color.white
                            if map { Map().allowsHitTesting(!trace) }
                            EPInkSurface(canvas: canvas).allowsHitTesting(!map || trace)
                        }.aspectRatio(4 / 3, contentMode: .fit).clipped().border(.secondary)
                        HStack {
                            ColorPicker(epText("筆色", "Ink"), selection: $color, supportsOpacity: false).fixedSize()
                            Slider(value: $width, in: 2...18).accessibilityLabel(epText("筆寬", "Width"))
                        }
                        HStack {
                            Button(epText("復原", "Undo")) { canvas.undoManager?.undo() }
                            Button(epText("重做", "Redo")) { canvas.undoManager?.redo() }
                            Button(epText("清空", "Clear"), role: .destructive) { canvas.drawing = PKDrawing() }
                        }.buttonStyle(.bordered)
                        if error { Text(epText("請先畫上筆跡，或減少筆畫。", "Draw a few strokes first, or simplify the drawing.")) }
                    }.padding()
                }
                .onAppear { pen() }
                .onChange(of: color) { _, _ in pen() }
                .onChange(of: width) { _, _ in pen() }
                .navigationTitle(epText("手寫圖層", "Handwriting"))
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button(epText("取消", "Cancel")) { dismiss() } }
                    ToolbarItem(placement: .confirmationAction) { Button(epText("加入", "Add")) { save() } }
                }
            }
        }
        private func pen() { canvas.tool = PKInkingTool(.pen, color: UIColor(color), width: width) }
        private func save() {
            let strokes = canvas.drawing
            guard !strokes.strokes.isEmpty else {
                error = true
                return
            }
            let rect = strokes.bounds.insetBy(dx: -4, dy: -4)
            for size in [900, 640, 440, 280] {
                let image = strokes.image(from: rect, scale: CGFloat(size) / max(rect.width, rect.height))
                if let bytes = image.pngData(), bytes.count < 123000 {
                    insert(bytes.base64EncodedString())
                    dismiss()
                    return
                }
            }
            error = true
        }
    }

    struct EPStudioRecommendations: View {
        @Binding var card: EPCard
        let imageURL: URL?
        @State private var choices: [EPTemplate] = []
        var body: some View {
            if imageURL != nil {
                DisclosureGroup(epText("依照片推薦版面", "Suggested layouts")) {
                    ForEach(choices) { template in
                        Button(template.title) { card.applyTemplate(template) }
                    }
                }.task(id: imageURL) {
                    guard let imageURL else { return }
                    choices = await Self.analyze(imageURL)
                }
            }
        }
        @concurrent static func analyze(_ url: URL) async -> [EPTemplate] {
            guard let src = CGImageSourceCreateWithURL(url as CFURL, nil),
                let img = CGImageSourceCreateThumbnailAtIndex(
                    src, 0,
                    [
                        kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceThumbnailMaxPixelSize: 64,
                        kCGImageSourceCreateThumbnailWithTransform: true,
                    ] as CFDictionary)
            else { return [] }
            var rgba = [UInt8](repeating: 0, count: 4)
            rgba.withUnsafeMutableBytes { bytes in
                CGContext(
                    data: bytes.baseAddress, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                    space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)?
                    .draw(img, in: CGRect(x: 0, y: 0, width: 1, height: 1))
            }
            let aspect = Double(img.width) / Double(img.height)
            let tone: EPTemplate =
                rgba[1] > max(rgba[0], rgba[2]) ? .botanical : (rgba[0] > rgba[2] ? .kissaten : .ukiyo)
            return [
                aspect > 1.3 ? .cinema : (aspect < 0.85 ? .swiss : .polaroid), tone,
                rgba.prefix(3).map(Int.init).reduce(0, +) < 240 ? .midnight : .gallery,
            ]
        }
    }
#endif

import CoreImage
// Run in Xcode RunCodeSnippet with EPCardExport.swift in the iOS simulator.
import PencilKit
import SwiftUI
import UIKit
import Vision

do {
    let points = (0...70).map { n in
        PKStrokePoint(
            location: CGPoint(x: Double(n) * 4.0, y: 50 + sin(Double(n) * 0.16) * 32), timeOffset: Double(n) / 100,
            size: CGSize(width: 5, height: 5), opacity: 1, force: 1, azimuth: 0, altitude: .pi / 2)
    }
    let stroke = PKStroke(
        ink: PKInk(.pen, color: .black), path: PKStrokePath(controlPoints: points, creationDate: Date()))
    let drawing = PKDrawing(strokes: [stroke])
    let image = drawing.image(from: drawing.bounds.insetBy(dx: -4, dy: -4), scale: 2)
    guard let png = image.pngData() else { throw CocoaError(.fileReadCorruptFile) }
    var card = EPCard()
    card.kind = .memory
    card.title = "Ink"
    var design = card.cardDesign
    var options = design.studioOptions
    var item = EPDesignLayer()
    item.kind = .photo
    item.image = png.base64EncodedString()
    options.layers = [item]
    design.studio = options
    card.design = design
    let store = EPStore(inMemory: true)
    defer { try? FileManager.default.removeItem(at: store.mediaRoot) }
    try store.save(card)
    let copy = try JSONDecoder().decode(EPCard.self, from: JSONEncoder().encode(card))
    print(
        "Ink", item.isValid, design.isValid, copy.cardDesign.studioOptions.layers.first?.image == item.image,
        store.cards.first?.cardDesign.studioOptions.layers.first?.image == item.image)
    let exported = try await EPHTMLPostcard(card: card, store: store)
    print("ink export", exported.data.count)
    let value = "EPTEST2026"
    if let qr = EPPostcardQR.image(value) {
        let renderer = ImageRenderer(
            content: qr.resizable().interpolation(.none).scaledToFit().frame(width: 126, height: 126).padding(12)
                .background(.white))
        renderer.scale = 3
        if let image = renderer.uiImage?.cgImage {
            let detector = CIDetector(
                ofType: CIDetectorTypeQRCode, context: CIContext(options: [.useSoftwareRenderer: true]),
                options: [CIDetectorAccuracy: CIDetectorAccuracyHigh])
            let result = detector?.features(in: CIImage(cgImage: image)).first as? CIQRCodeFeature
            print("QR", result?.messageString == value)
        }
    }
    if let data = UIImage(named: "MetArt436535")?.jpegData(compressionQuality: 0.7) {
        let url = store.newMediaURL(extension: "jpg")
        try data.write(to: url)
        print("recommend", await EPStudioRecommendations.analyze(url).map(\.rawValue))
        if let img = UIImage(data: data),
            let encoded = EPTraceCutout.encode(
                img, points: [CGPoint(x: 0.1, y: 0.1), CGPoint(x: 0.8, y: 0.8), CGPoint(x: 0.2, y: 0.8)])
        {
            print("trace", encoded.count < 170000, encoded.hasPrefix("iVBOR"))
        }

    }
} catch { print("FAIL", error) }

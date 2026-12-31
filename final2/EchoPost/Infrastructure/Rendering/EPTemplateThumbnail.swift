import SwiftUI
import ImageIO
#if os(iOS)
import UIKit
#else
import AppKit
#endif

@MainActor
enum EPThumbnailCache {
    #if os(iOS)
    static let images = NSCache<NSString, UIImage>()
    #else
    static let images = NSCache<NSString, NSImage>()
    #endif

    static func key(card: EPCard, imageURL: URL?) -> String {
        var value = Hasher()
        value.combine(card.template); value.combine(card.title); value.combine(card.place)
        value.combine(card.sender); value.combine(card.recipient); value.combine(card.duration)
        value.combine(card.category)
        value.combine(card.createdAt); value.combine(card.soundDescription); value.combine(card.waveform)
        value.combine(imageURL?.path)
        value.combine(card.isDemo); value.combine(card.usePhotoStamp)
        if [.fourViews, .collageDuo, .triptych].contains(card.template) { value.combine(card.albumPhotos?.prefix(3)) }
        value.combine(try? JSONEncoder().encode(card.cardDesign))
        return String(value.finalize())
    }

    static func image(card: EPCard, imageURL: URL?) async -> Image? {
        images.totalCostLimit = 16_000_000
        images.countLimit = 48
        let key = key(card: card, imageURL: imageURL) as NSString
        #if os(iOS)
        if let cached = images.object(forKey: key) { return Image(uiImage: cached) }
        #else
        if let cached = images.object(forKey: key) { return Image(nsImage: cached) }
        #endif
        let photo: EPExportPhoto?
        if let url = imageURL {
            photo = await EPMainPhotoCache.load(url)
            guard !Task.isCancelled else { return nil }
        } else if card.isDemo {
            #if os(iOS)
            let image = UIImage(named: EPArtLibrary.image(for: card.template))
            photo = image.map { EPExportPhoto(image: Image(uiImage: $0), aspect: $0.size.width / max(1, $0.size.height)) }
            #else
            let image = NSImage(named: EPArtLibrary.image(for: card.template))
            photo = image.map { EPExportPhoto(image: Image(nsImage: $0), aspect: $0.size.width / max(1, $0.size.height)) }
            #endif
        }
        else { photo = nil }
        let view = EPPostcardFront(card: card, imageURL: imageURL, compact: true)
            .frame(width: 280)
            .environment(\.epExportPhoto, photo)
            .environment(\.colorScheme, .light)
            .environment(\.dynamicTypeSize, .large)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 1
        #if os(iOS)
        guard let result = renderer.uiImage else { return nil }
        images.setObject(result, forKey: key, cost: Int(result.size.width * result.size.height * 4))
        return Image(uiImage: result)
        #else
        guard let result = renderer.nsImage else { return nil }
        images.setObject(result, forKey: key, cost: Int(result.size.width * result.size.height * 4))
        return Image(nsImage: result)
        #endif
    }
}

struct EPTemplateThumbnail: View {
    let card: EPCard
    let imageURL: URL?
    @State private var image: Image?

    var body: some View {
        ZStack {
            if let image { image.resizable().scaledToFit() }
            else { EPStyle.paper.overlay { ProgressView().controlSize(.small) } }
        }
        .frame(height: 185).frame(maxWidth: .infinity)
        .accessibilityHidden(true)
        .task(id: EPThumbnailCache.key(card: card, imageURL: imageURL)) {
            await Task.yield()
            guard !Task.isCancelled else { return }
            let result = await EPThumbnailCache.image(card: card, imageURL: imageURL)
            guard !Task.isCancelled else { return }
            image = result
        }
    }
}

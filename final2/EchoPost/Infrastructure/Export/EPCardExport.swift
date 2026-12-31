import SwiftUI
import UniformTypeIdentifiers
#if os(iOS)
import UIKit
#else
import AppKit
#endif

@MainActor
final class EPPhotoProbe {
    var frame: CGRect?
}

extension EnvironmentValues {
    @Entry var epPhotoProbe: EPPhotoProbe? = nil
}

struct EPCardImageDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.png] }
    var data: Data
    var photoBounds: CGRect?

    init(configuration: ReadConfiguration) throws {
        guard let bytes = configuration.file.regularFileContents else {
            throw EPFailure.message(String(localized: "無法讀取圖片。", bundle: EPInterfaceLanguage.bundle))
        }
        data = bytes
    }

    @MainActor
    init(card: EPCard, imageURL: URL?, back: Bool, albumPage: Int = 0, forWeb: Bool = false) throws {
        var photo: EPExportPhoto?
        #if os(iOS)
        let source = imageURL.flatMap { UIImage(contentsOfFile: $0.path) } ?? (card.isDemo ? UIImage(named: EPArtLibrary.image(for: card.template)) : nil)
        photo = source.map { EPExportPhoto(image: Image(uiImage: $0), aspect: $0.size.width / max(1, $0.size.height)) }
        #else
        let source = imageURL.flatMap { NSImage(contentsOf: $0) } ?? (card.isDemo ? NSImage(named: EPArtLibrary.image(for: card.template)) : nil)
        photo = source.map { EPExportPhoto(image: Image(nsImage: $0), aspect: $0.size.width / max(1, $0.size.height)) }
        #endif
        if !back, albumPage > 0, let photos = card.albumPhotos, photos.indices.contains(albumPage - 1) {
            photo = EPExportPhoto.albumImage(photos[albumPage - 1])
        }
        let probe = forWeb && !back ? EPPhotoProbe() : nil
        let content = EPExportCardView(card: card.displayingPhoto(albumPage), imageURL: imageURL, back: back, forWeb: forWeb)
            .coordinateSpace(name: "EPWebExport")
            .environment(\.epPhotoProbe, probe)
            .environment(\.epExportPhoto, photo)
            .environment(\.colorScheme, .light)
            .environment(\.dynamicTypeSize, .large)
        let renderer = ImageRenderer(content: content)
        renderer.scale = 2
        #if os(iOS)
        guard let image = renderer.uiImage, let bytes = image.pngData() else { throw EPFailure.message(String(localized: "圖片匯出未成功，請再試一次。", bundle: EPInterfaceLanguage.bundle)) }
        #else
        guard let image = renderer.nsImage, let tiff = image.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiff),
              let bytes = bitmap.representation(using: .png, properties: [:]) else {
            throw EPFailure.message(String(localized: "圖片匯出未成功，請再試一次。", bundle: EPInterfaceLanguage.bundle))
        }
        #endif
        if let frame = probe?.frame, !frame.isEmpty {
            photoBounds = frame.applying(CGAffineTransform(scaleX: 1 / image.size.width, y: 1 / image.size.height))
                .intersection(CGRect(x: 0, y: 0, width: 1, height: 1))
        }
        data = bytes
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

private struct EPExportCardView: View {
    let card: EPCard
    let imageURL: URL?
    let back: Bool
    let forWeb: Bool
    var body: some View {
        VStack(spacing: 17) {
            EPPostcardSides(card: card, back: back) {
                EPPostcardFront(card: card, imageURL: imageURL)
            }
            if !forWeb {
                Text(String(localized: "ECHOPOST · 圖片預覽，聲音請使用明信片檔案分享", bundle: EPInterfaceLanguage.bundle))
                    .font(.system(size: 11, design: .monospaced)).foregroundStyle(EPStyle.muted)
            }
        }
        .padding(forWeb ? 0 : 30).frame(width: forWeb ? 380 : 640).background(EPStyle.paper)
    }
}

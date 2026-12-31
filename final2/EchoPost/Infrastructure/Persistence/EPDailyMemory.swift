import Foundation
import ImageIO
import UniformTypeIdentifiers
import WidgetKit

nonisolated struct EPDailyMemory: Codable, Equatable, Sendable {
    let id: String
    let date: Date
    let place: String
    let sentence: String
    let image: String?
    let hasSound: Bool

    @MainActor
    static func eligible(_ card: EPCard, uid: String?) -> Bool {
        card.canAppearInWidget(uid: uid)
    }

    @MainActor
    init(_ card: EPCard) {
        id = card.id
        date = card.createdAt
        place = String(card.place.prefix(40))
        let text = card.message.trimmingCharacters(in: .whitespacesAndNewlines)
        let end = text.firstIndex { "。！？!?\n".contains($0) }
        sentence = String((text.isEmpty ? card.displayTitle : end.map { String(text[...$0]) } ?? text).prefix(70))
        image = card.imageFile
        hasSound = card.hasSound
    }

    @concurrent static func publish(_ entries: [Self], mediaRoot: URL) async {
        guard let root = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: "group.devplaceholder.O2A2IP2M.final2.daily") else { return }
        let index = root.appendingPathComponent("daily.json")
        let folder = root.appendingPathComponent("DailyPhotos")
        do {
            let sorted = entries.sorted { $0.id < $1.id }
            let previous = try? Data(contentsOf: index)
            if let previous, (try? JSONDecoder().decode([Self].self, from: previous)) == sorted { return }
            let data = try JSONEncoder().encode(sorted)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            var retained = Set<String>()
            for entry in entries {
                guard !Task.isCancelled else { return }
                guard let name = entry.image, !name.contains("/"), !name.contains(".."), !name.isEmpty else { continue }
                retained.insert(name)
                let destination = folder.appendingPathComponent(name)
                guard !FileManager.default.fileExists(atPath: destination.path) else { continue }
                let url = mediaRoot.appendingPathComponent(name)
                let options: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true,
                    kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: 900]
                guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
                      let thumbnail = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary),
                      let output = CGImageDestinationCreateWithURL(destination as CFURL, UTType.jpeg.identifier as CFString, 1, nil) else { continue }
                CGImageDestinationAddImage(output, thumbnail, nil)
                CGImageDestinationFinalize(output)
            }
            try Task.checkCancellation()
            try data.write(to: index, options: .atomic)
            for file in try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil) where !retained.contains(file.lastPathComponent) {
                try? FileManager.default.removeItem(at: file)
            }
            WidgetCenter.shared.reloadTimelines(ofKind: "DailyMemory")
        } catch {
            if !Task.isCancelled { print("每日回憶更新失敗：\(error.localizedDescription)") }
        }
    }
}
import SwiftUI
import WidgetKit
import ImageIO

struct Memory: Decodable {
    let id: String
    let date: Date
    let place: String
    let sentence: String
    let image: String?
    let hasSound: Bool
}

struct DayEntry: TimelineEntry {
    let date: Date
    let memory: Memory?
    let photo: CGImage?
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> DayEntry {
        DayEntry(date: .now, memory: Memory(id: "", date: .now, place: "台北", sentence: "今天的風，讓我想起那個下午。", image: nil, hasSound: true), photo: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (DayEntry) -> Void) {
        completion(context.isPreview ? placeholder(in: context) : entry(at: .now))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<DayEntry>) -> Void) {
        let now = Date()
        let tomorrow = Calendar.current.dateInterval(of: .day, for: now)?.end ?? now.addingTimeInterval(86400)
        completion(Timeline(entries: [entry(at: now), entry(at: tomorrow)], policy: .atEnd))
    }

    private func entry(at date: Date) -> DayEntry {
        guard let root = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: "group.devplaceholder.O2A2IP2M.final2.daily"),
              let data = try? Data(contentsOf: root.appendingPathComponent("daily.json")),
              let cards = try? JSONDecoder().decode([Memory].self, from: data), !cards.isEmpty else {
            return DayEntry(date: date, memory: nil, photo: nil)
        }
        // UUID order shuffles the collection once. Advance by local calendar day, including DST.
        let calendar = Calendar.current
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: Date(timeIntervalSince1970: 0)), to: calendar.startOfDay(for: date)).day ?? 0
        let card = cards[abs(days) % cards.count]
        var photo: CGImage?
        if let name = card.image, !name.contains("/"), !name.contains(".."),
           let source = CGImageSourceCreateWithURL(root.appendingPathComponent("DailyPhotos").appendingPathComponent(name) as CFURL, nil) {
            photo = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: 900
            ] as CFDictionary)
        }
        return DayEntry(date: date, memory: card, photo: photo)
    }
}

struct MemoryView: View {
    let entry: DayEntry
    @Environment(\.widgetFamily) private var family

    private var settings: UserDefaults? { UserDefaults(suiteName: "group.devplaceholder.O2A2IP2M.final2.daily") }
    private var style: Int { settings?.integer(forKey: "dailyStyle") ?? 0 }
    private var locked: Bool { settings?.bool(forKey: "EchoPost.requireUnlock") == true }

    private var link: URL? {
        var parts = URLComponents()
        parts.scheme = "echopost-memory"
        parts.host = "daily"
        if !locked, let card = entry.memory { parts.queryItems = [URLQueryItem(name: "id", value: card.id)] }
        return parts.url
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Label("每日回憶", systemImage: "envelope.open.fill")
                Spacer()
                if !locked && entry.memory?.hasSound == true { Image(systemName: "waveform") }
            }.font(.caption.bold())
            Spacer(minLength: 0)
            if locked {
                Label("EchoPost", systemImage: "lock.fill")
            } else if let card = entry.memory {
                Text(card.sentence).font(.system(family == .systemSmall ? .subheadline : (family == .systemLarge ? .title2 : .headline), design: .serif))
                    .lineLimit(family == .systemLarge ? 5 : 2).minimumScaleFactor(0.85)
                ViewThatFits(in: .horizontal) {
                    HStack { metadata(card) }
                    VStack(alignment: .leading, spacing: 1) { metadata(card) }
                }.font(.caption2)
            } else {
                Text("收藏第一張明信片，讓回憶從這裡開始。").font(.subheadline)
            }
        }
        .foregroundStyle(.white)
        .privacySensitive()
        .widgetURL(link)
        .containerBackground(for: .widget) {
            ZStack {
                Color(red: 0.13, green: 0.29, blue: 0.25)
                if locked {
                    Color(red: 0.13, green: 0.29, blue: 0.25)
                } else if let photo = entry.photo, style != 3 {
                    GeometryReader { proxy in
                        Image(decorative: photo, scale: 1).resizable().scaledToFill()
                            .frame(width: proxy.size.width, height: proxy.size.height).clipped()
                    }
                    if style == 1 {
                        Rectangle().strokeBorder(.white, lineWidth: 9)
                    } else if style == 2 {
                        Rectangle().strokeBorder(.white, style: StrokeStyle(lineWidth: 8, dash: [6,4]))
                    }
                    LinearGradient(colors: [.black.opacity(0.68), .black.opacity(0.28), .black.opacity(0.9)], startPoint: .top, endPoint: .bottom)
                } else {
                    if style == 3 {
                        Color(red: 0.39, green: 0.18, blue: 0.14)
                        Image(systemName: "envelope.fill").font(.system(size: 124)).opacity(0.16).foregroundStyle(.white)
                    }
                    Image(systemName: "envelope").font(.system(size: 80)).opacity(0.12).foregroundStyle(.white)
                }
            }
        }
    }

    @ViewBuilder
    private func metadata(_ card: Memory) -> some View {
        Text(card.date, format: .dateTime.year().month().day()).fixedSize()
        if !card.place.isEmpty { Label(card.place, systemImage: "mappin").lineLimit(1) }
    }
}

struct DailyMemory: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "DailyMemory", provider: Provider()) { entry in
            MemoryView(entry: entry)
        }
        .configurationDisplayName("每日回憶")
        .description("每天遇見一張收藏的明信片，點一下聆聽當時的聲音。")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}
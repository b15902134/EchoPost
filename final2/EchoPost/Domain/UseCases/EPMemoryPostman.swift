import Foundation

enum EPMemoryPostman {
    /// A single pass keeps large collections off the O(n log n) sorting path.
    static func pick(from cards: [EPCard], now: Date = .now, calendar: Calendar = .current) -> EPCard? {
        let today = calendar.dateComponents([.month, .day], from: now)
        // A memory from seven calendar days ago is eligible regardless of its time of day.
        let boundary = calendar.date(byAdding: .day, value: -6, to: calendar.startOfDay(for: now)) ?? now.addingTimeInterval(-6 * 86400)
        var best: EPCard?
        var bestPriority = -1
        for card in cards {
            guard !card.isDemo, !card.isLocked, card.kind == .memory, card.audioFile != nil,
                  card.createdAt < boundary, card.createdAt <= now else { continue }
            let date = calendar.dateComponents([.month, .day], from: card.createdAt)
            let priority = (date.month == today.month && date.day == today.day ? 4 : 0) + (card.favorite ? 2 : 0)
            let comesEarlier = best.map { card.createdAt < $0.createdAt || (card.createdAt == $0.createdAt && card.id < $0.id) } ?? true
            if priority > bestPriority || (priority == bestPriority && comesEarlier) {
                best = card
                bestPriority = priority
            }
        }
        return best
    }
}

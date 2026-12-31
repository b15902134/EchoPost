import Foundation

@MainActor final class EPCapsuleReminderAdapter: EPCapsuleReminder {
    func schedule(_ card: EPCard) async throws {
        _ = try await EPNotifications.schedule(card)
    }
}

import Foundation
import Observation

enum EPDeliveryChoice: Int { case privateMemory, future }
struct EPDeliveryOutcome {
    var source: EPCard
    var saved: EPCard
    var notice: String?
}

@MainActor @Observable
final class EPDeliveryCoordinator {
    private let repository: any EPCardRepository
    private let reminder: (any EPCapsuleReminder)?

    init(repository: any EPCardRepository, reminder: (any EPCapsuleReminder)? = nil) {
        self.repository = repository
        self.reminder = reminder
    }

    func complete(_ card: EPCard, choice: EPDeliveryChoice, unlockAt: Date) async throws -> EPDeliveryOutcome {
        guard card.isReady else { throw EPFailure.message(String(localized: "請確認標題和明信片內容是否完整。", bundle: EPInterfaceLanguage.bundle)) }
        var saved = card
        saved.kind = choice == .future ? .capsule : .memory
        saved.unlockAt = choice == .future ? unlockAt : nil
        try repository.save(saved)
        var notice: String?
        if choice == .future {
            do { try await reminder?.schedule(saved) }
            catch { notice = String(localized: "明信片已封存，提醒尚未排定；可在收藏查看開封日期。", bundle: EPInterfaceLanguage.bundle) }
        }
        return EPDeliveryOutcome(source:saved,saved:saved,notice:notice)
    }
}

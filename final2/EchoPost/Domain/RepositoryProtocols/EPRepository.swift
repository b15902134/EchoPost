import Foundation

@MainActor
protocol EPCardRepository: AnyObject {
    var cards: [EPCard] { get }
    func save(_ card: EPCard) throws
    func remove(_ card: EPCard) throws
    func fileURL(_ name: String?) -> URL?
    func newMediaURL(extension ext: String) -> URL
}

@MainActor protocol EPCapsuleReminder: AnyObject {
    func schedule(_ card: EPCard) async throws
}

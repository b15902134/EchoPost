import Foundation
import Observation

enum EPMainTab: Int, CaseIterable, Identifiable {
    case today, library, create, post, profile
    var id: Int { rawValue }
    var title: String {
        switch self { case .post: epText("郵局", "Post Office"); case .today: epText("今日", "Today"); case .library: String(localized: "收藏", bundle: EPInterfaceLanguage.bundle); case .create: String(localized: "製作", bundle: EPInterfaceLanguage.bundle); case .profile: String(localized: "我的", bundle: EPInterfaceLanguage.bundle) }
    }
}
enum EPAppScreen: Equatable {
    case main, compose(EPCard), detail(EPCard)
}
@MainActor @Observable
final class EPAppRouter {
    var tab = EPMainTab.today
    var screen = EPAppScreen.main
    private(set) var guidedCardID: String?

    func showLibrary() { tab = .library; screen = .main }

    func create(sender: String = "", guided: Bool = false) {
        var card = EPCard()
        card.sender = sender
        guidedCardID = guided ? card.id : nil
        screen = .compose(card)
    }
    func open(_ card: EPCard) { screen = card.kind == .draft ? .compose(card) : .detail(card) }
    func close() { guidedCardID = nil; screen = .main }
}

enum EPWorkspaceStep: Int {
    case templates = -1, sound, photos, writing, studio, preview

    var stage: EPWorkspaceStage {
        switch self {
        case .templates, .photos, .sound, .writing: .content
        case .studio: .design
        case .preview: .finish
        }
    }
}

enum EPWorkspaceStage: Int, CaseIterable {
    case content, design, finish
    var destination: EPWorkspaceStep {
        switch self {
        case .content: .photos
        case .design: .studio
        case .finish: .preview
        }
    }
    var title: String {
        switch self {
        case .content: String(localized: "內容", bundle: EPInterfaceLanguage.bundle)
        case .design: String(localized: "設計", bundle: EPInterfaceLanguage.bundle)
        case .finish: String(localized: "完成", bundle: EPInterfaceLanguage.bundle)
        }
    }
}

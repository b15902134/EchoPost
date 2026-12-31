import Foundation
import Observation

@MainActor @Observable
final class EPAppEnvironment {
    let store: EPStore
    let audio: EPAudio
    let router: EPAppRouter

    init(store: EPStore? = nil, audio: EPAudio? = nil, router: EPAppRouter? = nil) {
        self.store = store ?? EPStore()
        self.audio = audio ?? EPAudio()
        self.router = router ?? EPAppRouter()
    }
}

import Foundation

nonisolated enum EPRecordingPhase: String, Sendable, CaseIterable {
    case idle, preparing, recording, finishing, ready, failed
    var isBusy: Bool { self == .preparing || self == .recording || self == .finishing }
    var title: String {
        switch self {
        case .idle: String(localized: "準備收藏此刻", bundle: EPInterfaceLanguage.bundle)
        case .preparing: String(localized: "正在準備麥克風", bundle: EPInterfaceLanguage.bundle)
        case .recording: String(localized: "正在收藏這一刻", bundle: EPInterfaceLanguage.bundle)
        case .finishing: String(localized: "正在確認聲音檔案", bundle: EPInterfaceLanguage.bundle)
        case .ready: String(localized: "這段聲音，留下來了", bundle: EPInterfaceLanguage.bundle)
        case .failed: String(localized: "這次錄音尚未完成", bundle: EPInterfaceLanguage.bundle)
        }
    }
    func canTransition(to next: Self) -> Bool {
        if next == self { return true }
        switch (self, next) {
        case (.idle, .preparing), (.ready, .preparing), (.failed, .preparing),
             (.preparing, .recording), (.preparing, .failed), (.preparing, .idle),
             (.recording, .finishing), (.recording, .failed),
             (.finishing, .ready), (.finishing, .failed), (.finishing, .idle):
            return true
        default: return false
        }
    }
}

nonisolated struct EPSignalMonitor: Sendable {
    private(set) var quietSince: Double?
    private(set) var hint: String?
    mutating func update(decibels: Double, elapsed: Double) {
        let db = decibels.isFinite ? decibels : -160
        if db < -50 {
            if quietSince == nil { quietSince = elapsed }
            if elapsed - (quietSince ?? elapsed) >= 5 {
                hint = db < -90
                    ? String(localized: "目前幾乎沒有可辨識的輸入。安靜也可收藏；請確認麥克風或靠近聲源，完成後再試聽。", bundle: EPInterfaceLanguage.bundle)
                    : String(localized: "目前聲音較輕。安靜也可以收藏；可試著靠近聲源，完成後再試聽確認。", bundle: EPInterfaceLanguage.bundle)
            }
        } else { quietSince = nil; hint = nil }
    }
}

nonisolated struct EPCaptureReading: Sendable {
    var elapsed: Double
    var decibels: Double
    var recording: Bool
    var inputName: String
}

nonisolated struct EPPlaybackReading: Sendable {
    var progress: Double
    var playing: Bool
    var ended: Bool
}

nonisolated struct EPPCMAnalysis: Sendable {
    var decodedDuration: Double
    var waveform: [Double]
    var rootMeanSquare: Double
}

nonisolated struct EPRecordingInspection: Sendable {
    var duration: Double
    var byteCount: Int
    var waveform: [Double]
    var quiet: Bool
}

protocol EPAudioBackend: Sendable {
    nonisolated func beginRecording(id: UUID, url: URL) async throws -> String
    nonisolated func captureReading(id: UUID) async -> EPCaptureReading?
    nonisolated func endRecording(id: UUID) async throws -> URL
    nonisolated func cancelRecording(id: UUID) async
    nonisolated func beginPlayback(id: UUID, url: URL) async throws
    nonisolated func togglePlayback(id: UUID) async throws -> EPPlaybackReading
    nonisolated func playbackReading(id: UUID) async -> EPPlaybackReading?
    nonisolated func seekPlayback(id: UUID, fraction: Double) async
    nonisolated func stopPlayback(id: UUID) async
}

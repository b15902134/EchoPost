import Foundation
import AVFoundation
import Observation
import UserNotifications

@MainActor @Observable
final class EPAudio {
    private(set) var recordingPhase = EPRecordingPhase.idle
    var recording: Bool { recordingPhase == .recording }
    var preparingRecording: Bool { recordingPhase == .preparing }
    var recordingBusy: Bool { recordingPhase.isBusy }
    private(set) var microphoneDenied = false
    private(set) var playing = false
    private(set) var preparingPlayback = false
    private(set) var elapsed = 0.0
    private(set) var progress = 0.0
    private(set) var levels: [Double] = []
    private(set) var inputName = String(localized: "尚未啟用麥克風", bundle: EPInterfaceLanguage.bundle)
    private(set) var inputLevel = 0.0
    private(set) var inputDecibels = -160.0
    private(set) var recordingNotice: String?
    private(set) var validatedByteCount = 0
    private(set) var activeFile: String?
    var error: String?
    var finishedRecording: ((URL, Double, [Double]) -> Void)?
    var signalHint: String? {
        let messages = (recording ? [signal.hint, recordingNotice] : [recordingNotice]).compactMap { $0 }
        return messages.isEmpty ? nil : messages.joined(separator: "\n")
    }

    @ObservationIgnored private let backend: any EPAudioBackend
    @ObservationIgnored private let permission: @MainActor () async -> Bool
    @ObservationIgnored private let preparationTimeout: Duration
    @ObservationIgnored private var captureId: UUID?
    @ObservationIgnored private var destination: URL?
    @ObservationIgnored private var operationCompletion: ((URL, Double, [Double]) -> Void)?
    @ObservationIgnored private var captureTicker: Task<Void, Never>?
    @ObservationIgnored private var finishingTask: Task<Void, Never>?
    @ObservationIgnored private var captureCleanup: Task<Void, Never>?
    @ObservationIgnored private var playbackId: UUID?
    @ObservationIgnored private var playbackTicker: Task<Void, Never>?
    @ObservationIgnored private var playbackWork: Task<Void, Never>?
    @ObservationIgnored private var observers: [Task<Void, Never>] = []
    private var signal = EPSignalMonitor()

    init(backend: (any EPAudioBackend)? = nil,
         permission: (@MainActor () async -> Bool)? = nil,
         observeSystemChanges: Bool = true,
         preparationTimeout: Duration = .seconds(12)) {
        self.preparationTimeout = preparationTimeout
        self.backend = backend ?? EPAVAudioBackend.shared
        self.permission = permission ?? {
            #if os(iOS)
            switch AVAudioApplication.shared.recordPermission {
            case .granted: return true
            case .denied: return false
            case .undetermined: return await AVAudioApplication.requestRecordPermission()
            @unknown default: return false
            }
            #else
            switch AVCaptureDevice.authorizationStatus(for: .audio) {
            case .authorized: return true
            case .denied, .restricted: return false
            case .notDetermined: return await AVCaptureDevice.requestAccess(for: .audio)
            @unknown default: return false
            }
            #endif
        }
        #if os(iOS)
        if observeSystemChanges {
            observers.append(Task { [weak self] in
                for await notification in NotificationCenter.default.notifications(named: AVAudioSession.interruptionNotification) {
                    guard let self else { return }
                    guard let value = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                          AVAudioSession.InterruptionType(rawValue: value) == .began else { continue }
                    if self.recording { self.recordingNotice = String(localized: "音訊被系統中斷，正在嘗試保留片段；完成後請先試聽。", bundle: EPInterfaceLanguage.bundle) }
                    self.finishRecording()
                    self.stopPlayback()
                }
            })
            observers.append(Task { [weak self] in
                for await _ in NotificationCenter.default.notifications(named: AVAudioSession.routeChangeNotification) {
                    guard let self else { return }
                    if self.recording {
                        self.recordingNotice = String(localized: "音訊輸入裝置已變更，完成後請試聽確認。", bundle: EPInterfaceLanguage.bundle)
                    }
                }
            })
            observers.append(Task { [weak self] in
                for await _ in NotificationCenter.default.notifications(named: AVAudioSession.mediaServicesWereResetNotification) {
                    guard let self else { return }
                    self.recordingNotice = String(localized: "系統音訊服務已重啟，請確認片段後重新錄音。", bundle: EPInterfaceLanguage.bundle)
                    self.finishRecording()
                    self.stopPlayback()
                }
            })
        }
        #endif
    }

    private func transition(_ next: EPRecordingPhase) {
        guard recordingPhase.canTransition(to: next) else { return }
        recordingPhase = next
    }

    func startRecording(to url: URL) async {
        guard !recordingBusy else { return }
        stopPlayback()
        let id = UUID()
        captureId = id; destination = url; operationCompletion = finishedRecording
        error = nil; recordingNotice = nil; microphoneDenied = false
        elapsed = 0; levels = []; inputLevel = 0; validatedByteCount = 0
        inputName = String(localized: "正在取得音訊輸入", bundle: EPInterfaceLanguage.bundle); signal = EPSignalMonitor()
        transition(.preparing)
        // Permission or hardware startup may never return. Keep cancellation and navigation usable.
        let deadline = ContinuousClock.now.advanced(by: preparationTimeout)
        let watchdog = Task { [weak self] in
            do { try await Task.sleep(until: deadline, clock: .continuous) } catch { return }
            guard let self, self.captureId == id, self.preparingRecording else { return }
            self.captureId = nil
            self.destination = nil
            self.operationCompletion = nil
            self.inputName = String(localized: "尚未啟用麥克風", bundle: EPInterfaceLanguage.bundle)
            self.error = String(localized: "麥克風準備逾時。請確認系統權限與輸入裝置，可重試錄音、匯入聲音，或先略過。", bundle: EPInterfaceLanguage.bundle)
            self.transition(.failed)
            self.captureCleanup = Task { await self.backend.cancelRecording(id: id) }
        }
        defer { watchdog.cancel() }
        let cleanup = captureCleanup
        await cleanup?.value
        guard captureId == id, !Task.isCancelled else {
            if captureId == id { cancelPendingRecording() }
            return
        }
        let allowed = await permission()
        guard captureId == id, !Task.isCancelled else {
            if captureId == id { cancelPendingRecording() }
            return
        }
        guard allowed else {
            microphoneDenied = true
            error = String(localized: "尚未取得麥克風權限。請在系統設定允許 EchoPost 使用麥克風，或匯入音訊。", bundle: EPInterfaceLanguage.bundle)
            captureId = nil; destination = nil; operationCompletion = nil
            transition(.failed)
            return
        }
        do {
            let name = try await backend.beginRecording(id: id, url: url)
            guard captureId == id, !Task.isCancelled else {
                await backend.cancelRecording(id: id)
                if captureId == id { cancelPendingRecording() }
                return
            }
            inputName = name
            transition(.recording)
            captureTicker = Task { [weak self] in
                while !Task.isCancelled {
                    guard let self, self.captureId == id, self.recording else { return }
                    guard let sample = await self.backend.captureReading(id: id) else {
                        self.finishRecording(); return
                    }
                    guard self.captureId == id, self.recording else { return }
                    self.elapsed = max(self.elapsed, min(60, sample.elapsed))
                    self.inputName = sample.inputName
                    self.inputDecibels = sample.decibels.isFinite ? sample.decibels : -160
                    self.inputLevel = min(1, max(0, pow(10, self.inputDecibels / 40)))
                    self.levels.append(min(1, max(0, pow(10, self.inputDecibels / 20))))
                    if self.levels.count > 600 { self.levels.removeFirst() }
                    self.signal.update(decibels: self.inputDecibels, elapsed: self.elapsed)
                    if !sample.recording { self.finishRecording(); return }
                    do { try await Task.sleep(for: .milliseconds(100)) } catch { return }
                }
            }
        } catch {
            await backend.cancelRecording(id: id)
            guard captureId == id else { return }
            try? FileManager.default.removeItem(at: url)
            captureId = nil; destination = nil; operationCompletion = nil
            self.error = String(localized: "錄音未開始：", bundle: EPInterfaceLanguage.bundle) + error.localizedDescription + String(localized: " 請結束通話或其他錄音，確認麥克風權限與輸入裝置後重試。", bundle: EPInterfaceLanguage.bundle)
            transition(.failed)
        }
    }

    /// Permission dialogs may outlive the page; invalidating the ID prevents a late recording.
    func cancelPendingRecording() {
        guard preparingRecording, let id = captureId else { return }
        captureId = nil; destination = nil; operationCompletion = nil
        inputName = String(localized: "尚未啟用麥克風", bundle: EPInterfaceLanguage.bundle)
        transition(.idle)
        captureCleanup = Task { await backend.cancelRecording(id: id) }
    }

    func finishRecording() {
        guard recording, let id = captureId, let url = destination else { return }
        transition(.finishing)
        captureTicker?.cancel(); captureTicker = nil
        let complete = operationCompletion
        finishingTask = Task { [weak self] in
            guard let self else { return }
            defer {
                if self.captureId == id {
                    self.captureId = nil; self.destination = nil; self.operationCompletion = nil
                }
                self.finishingTask = nil
            }
            do {
                let finishedURL = try await self.backend.endRecording(id: id)
                let inspection = try await EPRecordedFileInspector.inspect(finishedURL)
                guard self.captureId == id else {
                    try? FileManager.default.removeItem(at: finishedURL); return
                }
                self.elapsed = inspection.duration
                self.levels = inspection.waveform
                self.validatedByteCount = inspection.byteCount
                if inspection.quiet {
                    self.recordingNotice = String(localized: "這段聲音很輕，已保留完整錄音。請試聽；安靜的環境不會被當作失敗。", bundle: EPInterfaceLanguage.bundle)
                }
                self.transition(.ready)
                complete?(finishedURL, inspection.duration, inspection.waveform)
            } catch {
                await self.backend.cancelRecording(id: id)
                try? FileManager.default.removeItem(at: url)
                guard self.captureId == id else { return }
                self.error = String(localized: "錄音未完成：", bundle: EPInterfaceLanguage.bundle) + error.localizedDescription + String(localized: " 原有收藏不會被覆寫。", bundle: EPInterfaceLanguage.bundle)
                self.transition(.failed)
            }
        }
    }

    func finishRecordingAndWait() async {
        if preparingRecording { cancelPendingRecording(); return }
        finishRecording()
        let pending = finishingTask
        await pending?.value
    }

    func play(_ url: URL) {
        guard !recordingBusy, !preparingPlayback else { return }
        if activeFile == url.lastPathComponent, let id = playbackId {
            playbackWork = Task { [weak self] in
                guard let self else { return }
                do {
                    let value = try await self.backend.togglePlayback(id: id)
                    guard self.playbackId == id else { return }
                    self.progress = value.progress; self.playing = value.playing
                    if value.playing { self.startPlaybackTicker(id: id) }
                    else { self.playbackTicker?.cancel() }
                } catch { if self.playbackId == id { self.error = error.localizedDescription } }
            }
            return
        }
        stopPlayback()
        let id = UUID()
        playbackId = id; activeFile = url.lastPathComponent; preparingPlayback = true
        playbackWork = Task { [weak self] in
            guard let self else { return }
            do {
                try await self.backend.beginPlayback(id: id, url: url)
                guard self.playbackId == id, !Task.isCancelled else {
                    await self.backend.stopPlayback(id: id); return
                }
                self.preparingPlayback = false; self.playing = true; self.progress = 0
                self.startPlaybackTicker(id: id)
            } catch {
                guard self.playbackId == id else { return }
                self.preparingPlayback = false
                self.playbackId = nil; self.activeFile = nil
                self.error = String(localized: "聲音暫時無法播放：", bundle: EPInterfaceLanguage.bundle) + error.localizedDescription
            }
        }
    }

    private func startPlaybackTicker(id: UUID) {
        playbackTicker?.cancel()
        playbackTicker = Task { [weak self] in
            while !Task.isCancelled {
                guard let self, self.playbackId == id else { return }
                guard let value = await self.backend.playbackReading(id: id) else {
                    if self.playbackId == id { self.playbackId = nil; self.activeFile = nil; self.playing = false }
                    return
                }
                guard self.playbackId == id, !Task.isCancelled else { return }
                self.progress = value.progress; self.playing = value.playing
                if value.ended { return }
                do { try await Task.sleep(for: .milliseconds(100)) } catch { return }
            }
        }
    }

    func seek(_ fraction: Double) {
        guard let id = playbackId, fraction.isFinite else { return }
        let position = min(1, max(0, fraction))
        progress = position
        Task { await backend.seekPlayback(id: id, fraction: position) }
    }

    func stopPlayback() {
        let id = playbackId
        playbackId = nil; activeFile = nil; playing = false; progress = 0; preparingPlayback = false
        playbackTicker?.cancel(); playbackWork?.cancel()
        playbackTicker = nil; playbackWork = nil
        if let id { Task { await backend.stopPlayback(id: id) } }
    }

    func importAudio(from source: URL, to destination: URL, start: Double = 0, end: Double? = nil) async throws -> Double {
        let asset = AVURLAsset(url: source)
        let total = try await asset.load(.duration).seconds
        guard total.isFinite, total >= 1 else { throw EPFailure.message(String(localized: "這個音訊檔沒有可用的聲音。", bundle: EPInterfaceLanguage.bundle)) }
        let length = min(60, min(end ?? total, total) - start)
        guard start.isFinite, end?.isFinite != false, start >= 0, length >= 1,
              let exporter = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetAppleM4A) else {
            throw EPFailure.message(String(localized: "裁切範圍至少需要一秒。", bundle: EPInterfaceLanguage.bundle))
        }
        do {
            exporter.timeRange = CMTimeRange(start: CMTime(seconds: start, preferredTimescale: 600), duration: CMTime(seconds: length, preferredTimescale: 600))
            exporter.metadata = []
            try await exporter.export(to: destination, as: .m4a)
            return try await EPRecordedFileInspector.inspect(destination).duration
        } catch {
            try? FileManager.default.removeItem(at: destination)
            throw error
        }
    }
}

enum EPNotifications {
    static func schedule(_ card: EPCard) async throws -> Bool {
        guard let date = card.unlockAt, date > .now else { return false }
        let center = UNUserNotificationCenter.current()
        guard try await center.requestAuthorization(options: [.alert, .sound]) else { return false }
        let content = UNMutableNotificationContent()
        content.title = String(localized: "一封來自過去的聲音", bundle: EPInterfaceLanguage.bundle)
        content.body = String(localized: "你留給自己的明信片，今天可以開封了。", bundle: EPInterfaceLanguage.bundle)
        content.sound = .default
        content.userInfo = ["postcardId": card.id]
        let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        try await center.add(UNNotificationRequest(identifier: card.id, content: content, trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: false)))
        return true
    }
}

import Foundation
import AVFoundation
import Testing
@testable import EPModelCore

actor RecordingBackendDouble: EPAudioBackend {
    var startupDelay: Duration = .zero
    var failStart = false
    var invalidFinish = false
    var autoStop = false
    var starts = 0
    var recordingId: UUID?
    var recordingURL: URL?
    var playbackId: UUID?
    var playbackActive = false

    func configure(delay: Duration = .zero, fail: Bool = false, invalid: Bool = false, auto: Bool = false) {
        startupDelay = delay; failStart = fail; invalidFinish = invalid; autoStop = auto
    }
    func beginRecording(id: UUID, url: URL) async throws -> String {
        starts += 1; recordingId = id; recordingURL = url
        try EPDemoSound.make(rain: false).write(to: url)
        if startupDelay != .zero { try await Task.sleep(for: startupDelay) }
        guard recordingId == id else { throw CancellationError() }
        if failStart { throw EPFailure.message("injected start failure") }
        return "測試替身，非麥克風"
    }
    func captureReading(id: UUID) -> EPCaptureReading? {
        guard recordingId == id else { return nil }
        return EPCaptureReading(elapsed: 59.9, decibels: -30, recording: !autoStop, inputName: "測試替身")
    }
    func endRecording(id: UUID) throws -> URL {
        guard recordingId == id, let url = recordingURL else { throw CancellationError() }
        recordingId = nil
        if invalidFinish { try Data().write(to: url) }
        return url
    }
    func cancelRecording(id: UUID) {
        guard recordingId == id else { return }
        recordingId = nil
        if let recordingURL { try? FileManager.default.removeItem(at: recordingURL) }
    }
    func beginPlayback(id: UUID, url: URL) async throws {
        playbackId = id
        try await Task.sleep(for: .milliseconds(80))
        guard playbackId == id else { throw CancellationError() }
        playbackActive = true
    }
    func togglePlayback(id: UUID) throws -> EPPlaybackReading {
        guard playbackId == id else { throw CancellationError() }
        playbackActive.toggle()
        return EPPlaybackReading(progress: 0.2, playing: playbackActive, ended: false)
    }
    func playbackReading(id: UUID) -> EPPlaybackReading? {
        guard playbackId == id else { return nil }
        return EPPlaybackReading(progress: 0.2, playing: playbackActive, ended: false)
    }
    func seekPlayback(id: UUID, fraction: Double) { }
    func stopPlayback(id: UUID) { if playbackId == id { playbackId = nil; playbackActive = false } }
}

@Suite @MainActor
struct RecordingReliabilityTests {
    private func url() -> URL { FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".wav") }

    @Test func stalledPermissionTimesOutAndLateApprovalCannotStartRecording() async throws {
        let backend = RecordingBackendDouble()
        var approval: CheckedContinuation<Bool, Never>?
        let audio = EPAudio(backend: backend, permission: {
            await withCheckedContinuation { approval = $0 }
        }, observeSystemChanges: false, preparationTimeout: .milliseconds(25))
        let destination = url()
        let start = Task { await audio.startRecording(to: destination) }
        for _ in 0..<200 {
            if audio.recordingPhase == .failed { break }
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(audio.recordingPhase == .failed)
        #expect(!audio.recordingBusy)
        #expect(audio.error?.contains("逾時") == true)
        approval?.resume(returning: true)
        await start.value
        #expect(await backend.starts == 0)
        #expect(!FileManager.default.fileExists(atPath: destination.path))
    }

    @Test func stalledHardwareTimesOutCleansFileAndAllowsRetry() async throws {
        let backend = RecordingBackendDouble()
        await backend.configure(delay: .milliseconds(600))
        let audio = EPAudio(backend: backend, permission: { true }, observeSystemChanges: false,
                            preparationTimeout: .milliseconds(250))
        let destination = url()
        let start = Task { await audio.startRecording(to: destination) }
        let deadline = ContinuousClock.now.advanced(by: .seconds(2))
        while audio.recordingPhase != .failed && ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(audio.recordingPhase == .failed)
        #expect(!audio.recordingBusy)
        await start.value
        #expect(!FileManager.default.fileExists(atPath: destination.path))
        await backend.configure()
        let retry = url()
        defer { try? FileManager.default.removeItem(at: retry) }
        await audio.startRecording(to: retry)
        #expect(audio.recording)
        await audio.finishRecordingAndWait()
        #expect(audio.recordingPhase == .ready)
    }

    @Test func permissionDeniedDoesNotStartOrCreateARecording() async {
        let backend = RecordingBackendDouble()
        let audio = EPAudio(backend: backend, permission: { false }, observeSystemChanges: false)
        let destination = url()
        await audio.startRecording(to: destination)
        #expect(audio.recordingPhase == .failed)
        #expect(audio.microphoneDenied)
        #expect(await backend.starts == 0)
        #expect(!FileManager.default.fileExists(atPath: destination.path))
    }

    @Test func leavingDuringPermissionPromptPreventsLateStart() async throws {
        let backend = RecordingBackendDouble()
        let audio = EPAudio(backend: backend, permission: { try? await Task.sleep(for: .milliseconds(100)); return true }, observeSystemChanges: false)
        let destination = url()
        let start = Task { await audio.startRecording(to: destination) }
        try await Task.sleep(for: .milliseconds(15))
        #expect(audio.preparingRecording)
        audio.cancelPendingRecording()
        await start.value
        #expect(audio.recordingPhase == .idle)
        #expect(await backend.starts == 0)
    }

    @Test func inactivePermissionDialogDoesNotCancelPreparation() async throws {
        let backend = RecordingBackendDouble()
        let audio = EPAudio(backend: backend, permission: { try? await Task.sleep(for: .milliseconds(60)); return true }, observeSystemChanges: false)
        let destination = url(); defer { try? FileManager.default.removeItem(at: destination) }
        let start = Task { await audio.startRecording(to: destination) }
        try await Task.sleep(for: .milliseconds(10))
        audio.finishRecording()
        await start.value
        #expect(audio.recordingPhase == .recording)
        await audio.finishRecordingAndWait()
        #expect(audio.recordingPhase == .ready)
    }

    @Test func leavingDuringBackendStartupRemovesOnlyItsTemporaryFile() async throws {
        let backend = RecordingBackendDouble(); await backend.configure(delay: .milliseconds(100))
        let audio = EPAudio(backend: backend, permission: { true }, observeSystemChanges: false)
        let destination = url()
        let start = Task { await audio.startRecording(to: destination) }
        try await Task.sleep(for: .milliseconds(20))
        audio.cancelPendingRecording()
        await start.value
        #expect(audio.recordingPhase == .idle)
        #expect(!FileManager.default.fileExists(atPath: destination.path))
        #expect(await backend.recordingId == nil)
    }

    @Test func immediateRetryWaitsForCancelledStartupCleanup() async throws {
        let backend = RecordingBackendDouble(); await backend.configure(delay: .milliseconds(80))
        let audio = EPAudio(backend: backend, permission: { true }, observeSystemChanges: false)
        let firstURL = url(), secondURL = url()
        defer { try? FileManager.default.removeItem(at: firstURL); try? FileManager.default.removeItem(at: secondURL) }
        let first = Task { await audio.startRecording(to: firstURL) }
        try await Task.sleep(for: .milliseconds(10))
        audio.cancelPendingRecording()
        await audio.startRecording(to: secondURL)
        await first.value
        #expect(audio.recordingPhase == .recording)
        #expect(!FileManager.default.fileExists(atPath: firstURL.path))
        await audio.finishRecordingAndWait()
        #expect(audio.recordingPhase == .ready)
        #expect(FileManager.default.fileExists(atPath: secondURL.path))
    }

    @Test func doubleStartIsIgnoredAndFinishWaitsForActualFileValidation() async {
        let backend = RecordingBackendDouble()
        let audio = EPAudio(backend: backend, permission: { true }, observeSystemChanges: false)
        let destination = url(); defer { try? FileManager.default.removeItem(at: destination) }
        var completed = 0
        var duration = 0.0
        audio.finishedRecording = { _, actual, waveform in completed += 1; duration = actual; #expect(waveform.count == 120) }
        await audio.startRecording(to: destination)
        await audio.startRecording(to: url())
        #expect(await backend.starts == 1)
        audio.finishRecording(); audio.finishRecording()
        await audio.finishRecordingAndWait()
        #expect(audio.recordingPhase == .ready)
        #expect(completed == 1)
        #expect(abs(duration - 12) < 0.02)
        #expect(audio.validatedByteCount > 44)
    }

    @Test func naturalStopUsesFileDurationInsteadOfLastMeterTime() async throws {
        let backend = RecordingBackendDouble(); await backend.configure(auto: true)
        let audio = EPAudio(backend: backend, permission: { true }, observeSystemChanges: false)
        let destination = url(); defer { try? FileManager.default.removeItem(at: destination) }
        await audio.startRecording(to: destination)
        for _ in 0..<100 {
            if !audio.recordingBusy { break }
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(audio.recordingPhase == .ready)
        #expect(abs(audio.elapsed - 12) < 0.02)
    }

    @Test func failedNewRecordingDoesNotDeliverOrLeavePartialFileAndCanRetry() async {
        let backend = RecordingBackendDouble(); await backend.configure(invalid: true)
        let audio = EPAudio(backend: backend, permission: { true }, observeSystemChanges: false)
        var delivered = 0
        audio.finishedRecording = { _, _, _ in delivered += 1 }
        let bad = url()
        await audio.startRecording(to: bad); await audio.finishRecordingAndWait()
        #expect(audio.recordingPhase == .failed)
        #expect(delivered == 0)
        #expect(!FileManager.default.fileExists(atPath: bad.path))
        await backend.configure()
        let good = url(); defer { try? FileManager.default.removeItem(at: good) }
        await audio.startRecording(to: good); await audio.finishRecordingAndWait()
        #expect(audio.recordingPhase == .ready)
        #expect(delivered == 1)
    }

    @Test func startFailureCleansItsPartialRecording() async {
        let backend = RecordingBackendDouble(); await backend.configure(fail: true)
        let audio = EPAudio(backend: backend, permission: { true }, observeSystemChanges: false)
        let destination = url()
        await audio.startRecording(to: destination)
        #expect(audio.recordingPhase == .failed)
        #expect(!FileManager.default.fileExists(atPath: destination.path))
    }

    @Test func stoppedPlaybackCannotReturnFromAnOlderAsyncStartup() async throws {
        let backend = RecordingBackendDouble()
        let audio = EPAudio(backend: backend, permission: { true }, observeSystemChanges: false)
        audio.play(url())
        try await Task.sleep(for: .milliseconds(10))
        audio.stopPlayback()
        try await Task.sleep(for: .milliseconds(120))
        #expect(!audio.playing)
        #expect(audio.activeFile == nil)
        #expect(await backend.playbackId == nil)
    }

    @Test func quietInputWarnsButDoesNotCreateAnErrorState() {
        var monitor = EPSignalMonitor()
        monitor.update(decibels: -100, elapsed: 1)
        monitor.update(decibels: -100, elapsed: 7)
        #expect(monitor.hint != nil)
        monitor.update(decibels: -20, elapsed: 8)
        #expect(monitor.hint == nil)
    }

    @Test func stateMachineRefusesSkippingValidation() {
        #expect(!EPRecordingPhase.recording.canTransition(to: .ready))
        #expect(EPRecordingPhase.recording.canTransition(to: .finishing))
        #expect(EPRecordingPhase.finishing.canTransition(to: .ready))
        #expect(!EPRecordingPhase.finishing.canTransition(to: .preparing))
    }

    @Test func silentButCompleteAudioIsAccepted() async throws {
        let destination = url(); defer { try? FileManager.default.removeItem(at: destination) }
        var data = EPDemoSound.make(rain: false)
        data.replaceSubrange(44..<data.count, with: Data(repeating: 0, count: data.count - 44))
        try data.write(to: destination)
        let result = try await EPRecordedFileInspector.inspect(destination)
        #expect(result.quiet)
        #expect(result.waveform.allSatisfy { $0 == 0 })
        #expect(abs(result.duration - 12) < 0.02)
    }

    @Test func emptyAndTruncatedFilesAreRejected() async throws {
        let destination = url(); defer { try? FileManager.default.removeItem(at: destination) }
        try Data().write(to: destination)
        await #expect(throws: (any Error).self) { _ = try await EPRecordedFileInspector.inspect(destination) }
        try EPDemoSound.make(rain: false).prefix(100).write(to: destination)
        await #expect(throws: (any Error).self) { _ = try await EPRecordedFileInspector.inspect(destination) }
    }

    @Test func fullSixtySecondPCMReadsRealDurationAndCompleteFrames() async throws {
        let destination = url()
        defer { try? FileManager.default.removeItem(at: destination) }
        let payloadSize = 60 * 8000 * 2
        var data = Data("RIFF".utf8)
        func append<T: FixedWidthInteger>(_ number: T) {
            var value = number.littleEndian
            withUnsafeBytes(of: &value) { data.append(contentsOf: $0) }
        }
        append(UInt32(36 + payloadSize)); data.append(Data("WAVEfmt ".utf8))
        append(UInt32(16)); append(UInt16(1)); append(UInt16(1)); append(UInt32(8000))
        append(UInt32(16000)); append(UInt16(2)); append(UInt16(16))
        data.append(Data("data".utf8)); append(UInt32(payloadSize))
        data.append(Data(repeating: 0, count: payloadSize))
        try data.write(to: destination)
        let result = try await EPRecordedFileInspector.inspect(destination)
        #expect(abs(result.duration - 60) < 0.01)
        #expect(result.waveform.count == 120)
        #expect(result.quiet)
    }
}

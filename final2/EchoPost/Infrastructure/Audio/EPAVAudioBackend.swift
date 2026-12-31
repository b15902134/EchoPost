import Foundation
import AVFoundation
import OSLog

/// AV objects and all synchronous session activation/deactivation stay on this actor.
actor EPAVAudioBackend: EPAudioBackend {
    static let shared = EPAVAudioBackend()
    nonisolated private static let logger = Logger(subsystem: "EchoPost", category: "AudioLifecycle")
    private var recorder: AVAudioRecorder?
    private var captureId: UUID?
    private var captureURL: URL?
    private var player: AVAudioPlayer?
    private var playbackId: UUID?
    private var paused = false
    private var playbackEnded = false
    private var postalPlayer: AVAudioPlayer?
    private var postalId: UUID?

    init() { }

    func beginRecording(id: UUID, url: URL) throws -> String {
        let began = ProcessInfo.processInfo.systemUptime
        defer {
            let milliseconds = (ProcessInfo.processInfo.systemUptime - began) * 1000
            Self.logger.notice("Capture setup duration: \(milliseconds, privacy: .public) ms; mainThread: \(Thread.isMainThread, privacy: .public)")
        }
        guard recorder == nil else { throw EPFailure.message(String(localized: "請先完成目前錄音。", bundle: EPInterfaceLanguage.bundle)) }
        stopPostalSound()
        if let playbackId { stopPlayback(id: playbackId) }
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            #if os(iOS)
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .allowBluetoothHFP])
            try session.setActive(true)
            #endif
            let created = try AVAudioRecorder(url: url, settings: [
                AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: 44100,
                AVNumberOfChannelsKey: 1, AVEncoderBitRateKey: 128000
            ])
            created.isMeteringEnabled = true
            guard created.prepareToRecord(), created.record(forDuration: 60) else {
                throw EPFailure.message(String(localized: "無法啟動麥克風。請檢查系統麥克風權限及聲音輸入裝置。", bundle: EPInterfaceLanguage.bundle))
            }
            recorder = created; captureId = id; captureURL = url
            return inputName()
        } catch {
            try? FileManager.default.removeItem(at: url)
            deactivateIfUnused()
            throw error
        }
    }

    func captureReading(id: UUID) -> EPCaptureReading? {
        guard captureId == id, let recorder else { return nil }
        recorder.updateMeters()
        return EPCaptureReading(elapsed: recorder.currentTime,
            decibels: Double(recorder.averagePower(forChannel: 0)),
            recording: recorder.isRecording, inputName: inputName())
    }

    func endRecording(id: UUID) throws -> URL {
        guard captureId == id, let url = captureURL else { throw CancellationError() }
        recorder?.stop()
        recorder = nil; captureId = nil; captureURL = nil
        deactivateIfUnused()
        return url
    }

    func cancelRecording(id: UUID) {
        guard captureId == id else { return }
        let url = captureURL
        recorder?.stop()
        recorder = nil; captureId = nil; captureURL = nil
        if let url { try? FileManager.default.removeItem(at: url) }
        deactivateIfUnused()
    }

    func beginPlayback(id: UUID, url: URL) throws {
        let began = ProcessInfo.processInfo.systemUptime
        defer {
            let milliseconds = (ProcessInfo.processInfo.systemUptime - began) * 1000
            Self.logger.notice("Playback setup duration: \(milliseconds, privacy: .public) ms; mainThread: \(Thread.isMainThread, privacy: .public)")
        }
        guard recorder == nil else { throw EPFailure.message(String(localized: "請先停止錄音，再試聽。", bundle: EPInterfaceLanguage.bundle)) }
        stopPostalSound()
        if let playbackId { stopPlayback(id: playbackId) }
        do {
            try activatePlayback()
            let created = try AVAudioPlayer(contentsOf: url)
            guard created.prepareToPlay(), created.play() else { throw EPFailure.message(String(localized: "這段聲音無法播放，請重新下載或錄製。", bundle: EPInterfaceLanguage.bundle)) }
            player = created; playbackId = id; paused = false; playbackEnded = false
        } catch { deactivateIfUnused(); throw error }
    }

    func togglePlayback(id: UUID) throws -> EPPlaybackReading {
        guard playbackId == id, let player else { throw CancellationError() }
        if player.isPlaying { player.pause(); paused = true }
        else {
            try activatePlayback()
            if playbackEnded || player.currentTime >= player.duration - 0.02 { player.currentTime = 0 }
            guard player.play() else { throw EPFailure.message(String(localized: "試聽無法恢復，請重新開啟這段聲音。", bundle: EPInterfaceLanguage.bundle)) }
            paused = false; playbackEnded = false
        }
        return playbackReading(id: id) ?? EPPlaybackReading(progress: 0, playing: false, ended: false)
    }

    func playbackReading(id: UUID) -> EPPlaybackReading? {
        guard playbackId == id, let player else { return nil }
        let ended = !paused && !player.isPlaying
        if ended && !playbackEnded {
            playbackEnded = true
            deactivateIfUnused()
        }
        return EPPlaybackReading(progress: ended ? 1 : min(1, max(0, player.currentTime / max(0.001, player.duration))),
                                 playing: player.isPlaying, ended: ended)
    }

    func seekPlayback(id: UUID, fraction: Double) {
        guard playbackId == id, let player else { return }
        player.currentTime = player.duration * min(1, max(0, fraction))
        playbackEnded = false
    }

    func stopPlayback(id: UUID) {
        guard playbackId == id else { return }
        player?.stop(); player = nil; playbackId = nil; paused = false; playbackEnded = false
        deactivateIfUnused()
    }

    func playPostalSound() async {
        // Decorative sounds must never change the session during capture or listening.
        guard recorder == nil, player?.isPlaying != true, !paused else { return }
        let id = UUID()
        stopPostalSound()
        let began = ProcessInfo.processInfo.systemUptime
        do {
            #if os(iOS)
            try AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
            try AVAudioSession.sharedInstance().setActive(true)
            #endif
            let created = try AVAudioPlayer(data: Self.postalData)
            guard created.prepareToPlay(), created.play() else {
                deactivateIfUnused()
                return
            }
            postalPlayer = created
            postalId = id
            let milliseconds = (ProcessInfo.processInfo.systemUptime - began) * 1000
            Self.logger.notice("Postal sound setup duration: \(milliseconds, privacy: .public) ms; mainThread: \(Thread.isMainThread, privacy: .public)")
            try? await Task.sleep(for: .milliseconds(250))
            // Recording, playback or a newer effect may have taken ownership while suspended.
            guard postalId == id else { return }
            stopPostalSound()
            deactivateIfUnused()
        } catch {
            stopPostalSound()
            deactivateIfUnused()
        }
    }

    private static let postalData = makePostalData()

    nonisolated private static func makePostalData() -> Data {
        let rate = 16000
        var pcm = Data()
        var seed: UInt32 = 12345
        for i in 0..<3200 {
            seed = 1664525 &* seed &+ 1013904223
            let noise = Double(seed) / Double(UInt32.max) * 2 - 1
            let envelope = sin(.pi * Double(i) / 3200) * 0.035
            var value = Int16(noise * envelope * 32767).littleEndian
            withUnsafeBytes(of: &value) { pcm.append(contentsOf: $0) }
        }
        var data = Data("RIFF".utf8)
        func number<T: FixedWidthInteger>(_ value: T) {
            var value = value.littleEndian
            withUnsafeBytes(of: &value) { data.append(contentsOf: $0) }
        }
        number(UInt32(36 + pcm.count)); data.append(Data("WAVEfmt ".utf8))
        number(UInt32(16)); number(UInt16(1)); number(UInt16(1)); number(UInt32(rate))
        number(UInt32(rate * 2)); number(UInt16(2)); number(UInt16(16))
        data.append(Data("data".utf8)); number(UInt32(pcm.count)); data.append(pcm)
        return data
    }

    private func stopPostalSound() {
        postalPlayer?.stop()
        postalPlayer = nil
        postalId = nil
    }

    private func inputName() -> String {
        #if os(iOS)
        let inputs = AVAudioSession.sharedInstance().currentRoute.inputs
        guard !inputs.isEmpty else { return String(localized: "等待音訊輸入", bundle: EPInterfaceLanguage.bundle) }
        #if targetEnvironment(simulator)
        return String(localized: "模擬器音訊輸入", bundle: EPInterfaceLanguage.bundle)
        #else
        return inputs.map { $0.portType == .builtInMic ? String(localized: "內建麥克風", bundle: EPInterfaceLanguage.bundle) : $0.portName }.joined(separator: "、")
        #endif
        #else
        return String(localized: "系統預設輸入 · ", bundle: EPInterfaceLanguage.bundle) + (AVCaptureDevice.default(for: .audio)?.localizedName ?? String(localized: "請檢查聲音設定", bundle: EPInterfaceLanguage.bundle))
        #endif
    }

    private func activatePlayback() throws {
        #if os(iOS)
        try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
        try AVAudioSession.sharedInstance().setActive(true)
        #endif
    }

    private func deactivateIfUnused() {
        guard recorder == nil, player?.isPlaying != true, postalPlayer?.isPlaying != true else { return }
        let began = ProcessInfo.processInfo.systemUptime
        defer {
            let milliseconds = (ProcessInfo.processInfo.systemUptime - began) * 1000
            Self.logger.notice("Audio deactivation duration: \(milliseconds, privacy: .public) ms; mainThread: \(Thread.isMainThread, privacy: .public)")
        }
        #if os(iOS)
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        #endif
    }
}

import Foundation
import Testing
@testable import EPModelCore

@Suite @MainActor
struct Studio3Tests {
    private var now: Date { Date(timeIntervalSince1970: 1797724800) }
    private func memory(days: Int = 30, favorite: Bool = false) -> EPCard {
        var card = EPCard()
        card.title = "一段回憶"; card.kind = .memory; card.audioFile = "sample.m4a"
        card.createdAt = now.addingTimeInterval(-Double(days) * 86400)
        card.favorite = favorite
        return card
    }

    @Test func earlierAssetVersionIsRetainedAndNewPresetsAreVersioned() throws {
        var old = EPStudioOptions(); old.assetVersion = 1
        #expect(old.isValid)
        let roundTrip = try JSONDecoder().decode(EPStudioOptions.self, from: JSONEncoder().encode(old))
        #expect(roundTrip.assetVersion == 1)
        #expect(EPCardDesign.preset(for: .seasons).studioOptions.assetVersion == 2)
        old.assetVersion = 3
        #expect(!old.isValid)
    }

    @Test func qrAcceptsOnlyCodePayloads() {
        #expect(EPCode.scannedCode(" ep-7k2m-9xq4-t6 ") == "EP-7K2M-9XQ4-T6")
        #expect(EPCode.scannedCode("7K2M9XQ4T6") == "EP-7K2M-9XQ4-T6")
        #expect(EPCode.scannedCode("https://example.com/EP-7K2M-9XQ4-T6") == nil)
        #expect(EPCode.scannedCode("EP-0000-1111-OO") == nil)
        #expect(EPCode.scannedCode("EP-7K2M-9XQ4-T6 extra") == nil)
    }

    @Test func qrPreservesAnUnprefixedCodeBeginningWithEP() {
        #expect(EPCode.scannedCode("EP2M9XQ4T6") == "EP-EP2M-9XQ4-T6")
    }

    @Test func postmanDoesNotRevealCapsulesDraftsExamplesOrFutureCards() {
        var capsule = memory(); capsule.kind = .capsule; capsule.unlockAt = now.addingTimeInterval(86400)
        var draft = memory(); draft.kind = .draft
        var demo = memory(); demo.isDemo = true
        var future = memory(); future.createdAt = now.addingTimeInterval(86400)
        var missing = memory(); missing.audioFile = nil
        #expect(EPMemoryPostman.pick(from: [capsule, draft, demo, future, missing, memory(days: 1)], now: now) == nil)
    }

    @Test func postmanPrefersAnniversaryThenFavorite() {
        var calendar = Calendar(identifier: .gregorian); calendar.timeZone = TimeZone.gmt
        var anniversary = memory(); anniversary.createdAt = calendar.date(byAdding: .year, value: -1, to: now) ?? now.addingTimeInterval(-365 * 86400)
        let favorite = memory(days: 60, favorite: true)
        #expect(EPMemoryPostman.pick(from: [favorite, anniversary], now: now, calendar: calendar)?.id == anniversary.id)
        #expect(EPMemoryPostman.pick(from: [memory(days: 90), favorite], now: now, calendar: calendar)?.id == favorite.id)
    }

    @Test func postmanEligibilityUsesCalendarDaysRatherThanElapsedHours() throws {
        var calendar = Calendar(identifier: .gregorian); calendar.timeZone = .gmt
        let start = calendar.startOfDay(for: now)
        var seven = memory()
        seven.createdAt = try #require(calendar.date(byAdding: .day, value: -7, to: start)).addingTimeInterval(23 * 3600)
        var six = memory()
        six.createdAt = try #require(calendar.date(byAdding: .day, value: -6, to: start))
        #expect(EPMemoryPostman.pick(from: [six], now: now, calendar: calendar) == nil)
        #expect(EPMemoryPostman.pick(from: [six, seven], now: now, calendar: calendar)?.id == seven.id)
    }

    @Test func postmanTieIsStableAcrossInputOrder() {
        var a = memory(); a.id = "a"
        var b = memory(); b.id = "b"
        #expect(EPMemoryPostman.pick(from: [b, a], now: now)?.id == "a")
        #expect(EPMemoryPostman.pick(from: [a, b], now: now)?.id == "a")
    }

    @Test func audioWaveformUsesActualSamplesIncludingSilence() async throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".wav")
        defer { try? FileManager.default.removeItem(at: url) }
        let data = EPDemoSound.make(rain: false)
        try data.write(to: url)
        let wave = try await EPAudioAnalysis.waveform(from: url)
        #expect(wave.count == 120)
        #expect(wave.allSatisfy { $0.isFinite && (0...1).contains($0) })
        #expect((wave.max() ?? 0) > 0.01)
        #expect(Set(wave.map { Int($0 * 10000) }).count > 10)
        var silence = data
        silence.replaceSubrange(44..<silence.count, with: Data(repeating: 0, count: silence.count - 44))
        try silence.write(to: url)
        let quiet = try await EPAudioAnalysis.waveform(from: url)
        #expect(quiet.allSatisfy { $0 == 0 })
    }

    @Test func malformedAudioFailsWithoutFabricatedWaveform() async {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".wav")
        await #expect(throws: (any Error).self) { _ = try await EPAudioAnalysis.waveform(from: url) }
    }
}

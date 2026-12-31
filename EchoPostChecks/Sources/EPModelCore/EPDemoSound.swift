import Foundation

enum EPDemoSound {
    // Deterministic procedural ambience, explicitly labeled as synthesized examples.
    static func make(rain: Bool) -> Data {
        let rate = 22050
        let count = rate * 12
        var pcm = Data(capacity: count * 2)
        var seed: UInt32 = 73429
        var low = 0.0
        for index in 0..<count {
            seed = 1664525 &* seed &+ 1013904223
            let noise = Double(seed) / Double(UInt32.max) * 2 - 1
            low = low * 0.94 + noise * 0.06
            let time = Double(index) / Double(rate)
            let envelope = min(1, time / 0.3) * min(1, (12 - time) / 0.5)
            let swell = 0.3 + 0.7 * pow((sin(time * 0.9) + 1) / 2, 2)
            let value = (rain ? noise * 0.12 + low * 0.8 : low * swell * 2) * envelope
            var sample = Int16(max(-1, min(1, value)) * 26000).littleEndian
            withUnsafeBytes(of: &sample) { pcm.append(contentsOf: $0) }
        }
        var result = Data("RIFF".utf8)
        func u32(_ value: UInt32) { var v = value.littleEndian; withUnsafeBytes(of: &v) { result.append(contentsOf: $0) } }
        func u16(_ value: UInt16) { var v = value.littleEndian; withUnsafeBytes(of: &v) { result.append(contentsOf: $0) } }
        u32(UInt32(36 + pcm.count)); result.append(Data("WAVEfmt ".utf8))
        u32(16); u16(1); u16(1); u32(UInt32(rate)); u32(UInt32(rate * 2)); u16(2); u16(16)
        result.append(Data("data".utf8)); u32(UInt32(pcm.count)); result.append(pcm)
        return result
    }
}


extension EPStore {
    func seedExamples() async throws {
        guard !cards.contains(where: { $0.isDemo }) else { return }
        for (index, title) in ["想把今天的海寄給你", "雨停之前，先休息一下"].enumerated() {
            var card = EPCard()
            card.title = title
            card.message = index == 0 ? "有些距離，可以用一段聲音拉近。\n\n這是一張離線示範明信片。試著翻面、播放，再錄下真正屬於你的世界。"
                : "今天的事情先放一邊。\n\n留三十秒給自己，聽聽窗外。這段音訊是合成示意，不是真實現場錄音。"
            card.soundDescription = "合成示範：\(index == 0 ? "海浪" : "雨聲")，非現場錄音。"
            card.sender = "EchoPost"
            card.recipient = "正在閱讀的你"
            card.place = index == 0 ? "想像中的海邊" : "窗邊"
            card.category = index == 0 ? "旅行" : "日常"
            card.template = index == 0 ? .voyage : .everyday
            card.kind = .memory
            card.isDemo = true
            card.duration = 12
            let url = newMediaURL(extension: "wav")
            try EPDemoSound.make(rain: index == 1).write(to: url, options: .atomic)
            card.audioFile = url.lastPathComponent
            card.waveform = try await EPAudioAnalysis.waveform(from: url)
            try Task.checkCancellation()
            try save(card)
        }
    }
}

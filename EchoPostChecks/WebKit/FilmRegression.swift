// Run in Xcode RunCodeSnippet with EPCardExport.swift in the iOS simulator.
import AVFoundation
import Foundation
import WebKit

let ephemeral = EPStore(inMemory: true)
defer { try? FileManager.default.removeItem(at: ephemeral.mediaRoot) }

enum EPFixtureRain {
    // Deterministic procedural ambience, explicitly labeled as synthesized examples.
    static func make(rain: Bool) -> Data {
        let rate = 22050
        let count = rate * 12
        var pcm = Data(capacity: count * 2)
        var seed: UInt32 = 73429
        var low = 0.0
        for index in 0..<count {
            seed = 1_664_525 &* seed &+ 1_013_904_223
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
        func u32(_ value: UInt32) {
            var v = value.littleEndian
            withUnsafeBytes(of: &v) { result.append(contentsOf: $0) }
        }
        func u16(_ value: UInt16) {
            var v = value.littleEndian
            withUnsafeBytes(of: &v) { result.append(contentsOf: $0) }
        }
        u32(UInt32(36 + pcm.count))
        result.append(Data("WAVEfmt ".utf8))
        u32(16)
        u16(1)
        u16(1)
        u32(UInt32(rate))
        u32(UInt32(rate * 2))
        u16(2)
        u16(16)
        result.append(Data("data".utf8))
        u32(UInt32(pcm.count))
        result.append(pcm)
        return result
    }
}

do {
    var demo = EPCard()
    let wav = ephemeral.newMediaURL(extension: "wav")
    try EPFixtureRain.make(rain: true).write(to: wav)
    demo.audioFile = wav.lastPathComponent
    demo.duration = 12
    demo.waveform = try await EPAudioAnalysis.waveform(from: wav)
    demo.kind = .memory
    demo.applyTemplate(.vinyl)
    demo.isDemo = true
    demo.title = "窗邊的雨聲"
    demo.message = "在雨裡等一班車。"
    let imageData = UIImage(named: "MetArt436535")!.jpegData(compressionQuality: 0.7)!
    let photo = ephemeral.newMediaURL(extension: "png")
    try imageData.write(to: photo)
    demo.imageFile = photo.lastPathComponent
    demo.albumPhotos = [UIImage(named: "MetArt45434")!.jpegData(compressionQuality: 0.7)!]
    let film = try await EPFilm.make(demo, store: ephemeral)
    let destination = ephemeral.newMediaURL(extension: "mp4")
    try film.data.write(to: destination)
    let asset = AVURLAsset(url: destination)
    print(
        "tracks", try await asset.loadTracks(withMediaType: .video).count,
        try await asset.loadTracks(withMediaType: .audio).count, try await asset.load(.duration).seconds,
        film.data.count)
    let gen = AVAssetImageGenerator(asset: asset)
    let image = try await gen.image(at: CMTime(seconds: 1, preferredTimescale: 600)).image
    print(image.width, image.height)
} catch { print("FAIL", error) }

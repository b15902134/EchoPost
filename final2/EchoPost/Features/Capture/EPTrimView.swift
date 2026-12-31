import SwiftUI
struct EPTrimView: View {
    let card: EPCard
    let store: EPStore
    let audio: EPAudio
    let onSave: (EPCard) -> Void
    @State private var start = 0.0
    @State private var end = 1.0
    @State private var working = false
    @State private var error: String?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section(String(localized: "保留的聲音範圍", bundle: EPInterfaceLanguage.bundle)) {
                    Text(String(localized: "起點 \(EPTime.string(start))", bundle: EPInterfaceLanguage.bundle))
                    Slider(value: $start, in: 0...max(0.01, end - 1))
                        .accessibilityLabel(String(localized: "聲音裁切起點", bundle: EPInterfaceLanguage.bundle)).accessibilityValue(EPTime.string(start))
                    Text(String(localized: "終點 \(EPTime.string(end))", bundle: EPInterfaceLanguage.bundle))
                    Slider(value: $end, in: min(card.duration, start + 1)...max(start + 1, card.duration))
                        .accessibilityLabel(String(localized: "聲音裁切終點", bundle: EPInterfaceLanguage.bundle)).accessibilityValue(EPTime.string(end))
                    Text(String(localized: "保留 \(EPTime.string(end - start))；原始收藏不會被改寫。", bundle: EPInterfaceLanguage.bundle)).font(.caption)
                }
                if let error { Text(error).foregroundStyle(.red) }
                Button(working ? String(localized: "正在裁切…", bundle: EPInterfaceLanguage.bundle) : String(localized: "套用裁切", bundle: EPInterfaceLanguage.bundle)) {
                    Task {
                        working = true
                        defer { working = false }
                        do {
                            guard let source = store.fileURL(card.audioFile) else { return }
                            let url = store.newMediaURL(extension: "m4a")
                            let duration = try await audio.importAudio(from: source, to: url, start: start, end: end)
                            var updated = card
                            updated.audioFile = url.lastPathComponent
                            updated.duration = duration
                            updated.waveform = try await EPAudioAnalysis.waveform(from: url)
                            onSave(updated)
                            dismiss()
                        } catch { self.error = error.localizedDescription }
                    }
                }.disabled(working || end - start < 1)
            }
            .navigationTitle(String(localized: "裁切聲音", bundle: EPInterfaceLanguage.bundle))
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button(String(localized: "取消", bundle: EPInterfaceLanguage.bundle)) { dismiss() } } }
            .onAppear { end = card.duration }
        }
    }
}


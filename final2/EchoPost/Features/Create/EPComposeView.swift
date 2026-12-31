import SwiftUI
import PhotosUI
import TipKit
import MapKit
import UniformTypeIdentifiers

private struct EPFirstSoundTip: Tip {
    let english: Bool

    var title: Text {
        Text(verbatim: english ? "What can you hear around you?" : "現在，你聽見了什麼？")
    }

    var message: Text? {
        Text(verbatim: english
            ? "Try recording ten seconds of rain or footsteps. You can also choose a Chopin nocturne."
            : "試著錄下十秒鐘的雨聲或腳步聲。也可以選一首蕭邦夜曲。")
    }

    var image: Image? { Image(systemName: "waveform") }
}

struct EPComposeView: View {
    @Environment(\.locale) private var interfaceLocale
    private var soundTip: EPFirstSoundTip {
        EPFirstSoundTip(english: interfaceLocale.language.languageCode?.identifier == "en")
    }
    let store: EPStore
    let audio: EPAudio
    private let onClose: (() -> Void)?
    @State private var card: EPCard
    @State private var library = EPDesignLibrary()
    @State private var editor = EPEditorSession()
    @State private var guided: Bool
    @State private var templateFamily = "全部"
    @State private var step: EPWorkspaceStep
    @State private var photos: [PhotosPickerItem] = []
    @State private var albumPage = 0
    @State private var showBack = false
    @State private var previewPage = 0
    @State private var previewBack = false
    private var remainingPhotos: Int {
        max(0, EPCard.photoLimit - (card.imageFile == nil ? 0 : 1) - (card.albumPhotos?.count ?? 0))
    }
    @State private var importAudio = false
    @State private var camera = false
    @State private var showTrim = false
    @State private var previousSound: EPCard?
    @Environment(\.colorScheme) private var colorScheme
    @State private var musicFiles: [Int: String] = [:]
    @State private var sessionMedia: Set<String> = []

    private func newEditorFile(_ ext: String) -> URL {
        let url = store.newMediaURL(extension: ext)
        sessionMedia.insert(url.lastPathComponent)
        return url
    }

    private func finishMediaSession() {
        store.discardUnusedMedia(sessionMedia)
        sessionMedia.removeAll()
        musicFiles.removeAll()
    }
    @State private var selectedNocturne: Nocturne?

    private struct Nocturne: Identifiable {
        let id: Int
        let work: String
        let pianist: String
        var title: String { String(localized: "第 \(id) 首 · \(work)", bundle: EPInterfaceLanguage.bundle) }
        var resource: String { id == 16 ? "ChopinOp55No2" : "Nocturne\(id)" }

        // CC0 recordings from Wikimedia Commons, excerpted with a four-second fade.
        static var all: [Nocturne] { [
            Nocturne(id: 1, work: String(localized: "降B小調 · Op. 9 No. 1", bundle: EPInterfaceLanguage.bundle), pianist: "Olga Gurevich"),
            Nocturne(id: 2, work: String(localized: "降E大調 · Op. 9 No. 2", bundle: EPInterfaceLanguage.bundle), pianist: "Frank Levy"),
            Nocturne(id: 3, work: String(localized: "B大調 · Op. 9 No. 3", bundle: EPInterfaceLanguage.bundle), pianist: "Xuan He"),
            Nocturne(id: 4, work: String(localized: "F大調 · Op. 15 No. 1", bundle: EPInterfaceLanguage.bundle), pianist: "Luke Faulkner"),
            Nocturne(id: 5, work: String(localized: "升F大調 · Op. 15 No. 2", bundle: EPInterfaceLanguage.bundle), pianist: "Luke Faulkner"),
            Nocturne(id: 6, work: String(localized: "G小調 · Op. 15 No. 3", bundle: EPInterfaceLanguage.bundle), pianist: "Olga Gurevich"),
            Nocturne(id: 7, work: String(localized: "升C小調 · Op. 27 No. 1", bundle: EPInterfaceLanguage.bundle), pianist: "Luke Faulkner"),
            Nocturne(id: 8, work: String(localized: "降D大調 · Op. 27 No. 2", bundle: EPInterfaceLanguage.bundle), pianist: "Frank Levy"),
            Nocturne(id: 9, work: String(localized: "B大調 · Op. 32 No. 1", bundle: EPInterfaceLanguage.bundle), pianist: "Frank Levy"),
            Nocturne(id: 10, work: String(localized: "降A大調 · Op. 32 No. 2", bundle: EPInterfaceLanguage.bundle), pianist: "Olga Gurevich"),
            Nocturne(id: 11, work: String(localized: "G小調 · Op. 37 No. 1", bundle: EPInterfaceLanguage.bundle), pianist: "Luis Sarro"),
            Nocturne(id: 12, work: String(localized: "G大調 · Op. 37 No. 2", bundle: EPInterfaceLanguage.bundle), pianist: "Olga Gurevich"),
            Nocturne(id: 13, work: String(localized: "C小調 · Op. 48 No. 1", bundle: EPInterfaceLanguage.bundle), pianist: "Luke Faulkner"),
            Nocturne(id: 14, work: String(localized: "升F小調 · Op. 48 No. 2", bundle: EPInterfaceLanguage.bundle), pianist: "Luke Faulkner"),
            Nocturne(id: 15, work: String(localized: "F小調 · Op. 55 No. 1", bundle: EPInterfaceLanguage.bundle), pianist: "Luke Faulkner"),
            Nocturne(id: 16, work: String(localized: "降E大調 · Op. 55 No. 2", bundle: EPInterfaceLanguage.bundle), pianist: "Xuan He"),
            Nocturne(id: 17, work: String(localized: "B大調 · Op. 62 No. 1", bundle: EPInterfaceLanguage.bundle), pianist: "Olga Gurevich"),
            Nocturne(id: 18, work: String(localized: "E大調 · Op. 62 No. 2", bundle: EPInterfaceLanguage.bundle), pianist: "Luke Faulkner"),
            Nocturne(id: 19, work: String(localized: "E小調 · Op. 72 No. 1", bundle: EPInterfaceLanguage.bundle), pianist: "Luke Faulkner"),
            Nocturne(id: 20, work: String(localized: "升C小調 · B. 49", bundle: EPInterfaceLanguage.bundle), pianist: "Frank Levy"),
            Nocturne(id: 21, work: String(localized: "C小調 · B. 108", bundle: EPInterfaceLanguage.bundle), pianist: "Diana Hughes")
        ] }
    }

    @State private var confirmRerecord = false

    @State private var confirmDiscard = false
    @State private var discarded = false
    private var sealForLater: Bool { card.unlockAt != nil }
    private var unlockDate: Date { card.unlockAt ?? Date.now.addingTimeInterval(86400) }
    private var capsuleToggle: Binding<Bool> {
        Binding(get: { sealForLater }, set: { card.unlockAt = $0 ? unlockDate : nil })
    }
    private var capsuleDate: Binding<Date> {
        Binding(get: { unlockDate }, set: { card.unlockAt = $0 })
    }
    @State private var submitting = false
    @State private var exitError: String?

    private var canAutosave: Bool {
        result == nil && !discarded && !submitting
    }
    @State private var location = EPLocation()
    @State private var includeCoordinates = false
    @State private var pickingLocation = false
    @State private var notice: String?
    @State private var result: EPCard?
    @State private var deliveryCoordinator: EPDeliveryCoordinator
    @State private var working = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase

    init(card: EPCard, store: EPStore, audio: EPAudio, guided: Bool = false, onClose: (() -> Void)? = nil) {
        _guided = State(initialValue: guided)

        let initial = card
        let isNew = card.design == nil && card.imageFile == nil && card.audioFile == nil && card.title.isEmpty && card.message.isEmpty
        _step = State(initialValue: isNew ? .templates : .photos)
        _includeCoordinates = State(initialValue: initial.latitude != nil && initial.longitude != nil)
        _card = State(initialValue: initial)
        _deliveryCoordinator = State(initialValue: EPDeliveryCoordinator(repository: store, reminder: EPCapsuleReminderAdapter()))
        self.store = store
        self.audio = audio
        self.onClose = onClose
    }

    private var needsSound: Bool { card.audioFile == nil || card.duration < 1 }
    private var needsTitle: Bool { card.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    private var guideTab: EPWorkspaceStep? {
        guard guided else { return nil }
        switch step {
        case .photos where card.imageFile != nil: return .sound
        case .sound where !needsSound && !audio.recordingBusy: return .writing
        default: return nil
        }
    }

    private var guideMessage: String {
        switch step {
        case .templates:
            return epText("點「使用推薦模板」開始，或往下挑一款。", "Use the recommended template or scroll to choose one.")
        case .photos:
            if card.imageFile == nil {
                return epText("選一張照片，或點「加入聲音」跳過照片。", "Choose a photo, or tap Add Sound to skip it.")
            }
            return epText("照片已加入。點「聲音」繼續，或直接寫文字。", "Photo added. Choose Sound or go straight to Text.")
        case .sound:
            switch audio.recordingPhase {
            case .preparing: return epText("正在準備麥克風。開始計時後再說話。", "Wait for the timer to start before speaking.")
            case .recording: return epText("錄滿一秒後可點停止，最長錄製 60 秒。", "Tap Stop after one second. Recording ends at 60 seconds.")
            case .finishing: return epText("正在儲存錄音，完成後就能試聽。", "Saving your recording. You can listen when it’s ready.")
            default: break
            }
            if !needsSound { return epText("試聽聲音，再點「文字」寫信。", "Listen back, then tap Text to write your message.") }
            return epText("點麥克風開始錄音，或點「文字」略過。", "Tap the microphone to record, or Text to skip.")
        case .writing:
            if needsTitle { return epText("先寫下明信片標題，內文可以留白。", "Give your postcard a title. The message is optional.") }
            return epText("標題已填好。點「前往設計」調整版面。", "Title added. Open the design editor to arrange your card.")
        case .studio:
            return epText("用「新增」放入文字或貼紙。完成後點「下一步」。", "Use Add for text or stickers. Tap Next to preview.")
        case .preview:
            if needsTitle { return epText("還缺標題。點「檢查明信片內容」回去填寫。", "A title is required. Review the postcard to add one.") }
            if card.hasSound && needsSound { return epText("錄音需滿一秒。請返回聲音頁重新錄製。", "Record at least one second of sound before saving.") }
            if sealForLater {
                return unlockDate <= .now
                    ? epText("請選擇未來的開封時間。", "Choose a future opening date.")
                    : epText("確認開封時間再封存。到期前無法開啟或分享。", "Check the date before sealing. You can open and share it after that date.")
            }
            return epText("翻面檢查內容，儲存到收藏後再決定是否寄出。", "Check both sides, then save. You can decide whether to send it later.")
        }
    }

    private func close() {
        if let onClose { onClose() } else { dismiss() }
    }

    private func selectStep(_ index: EPWorkspaceStep) async {
        guard !working else { return }
        working = true
        defer { working = false }
        await audio.finishRecordingAndWait()
        audio.stopPlayback()
        showTrim = false
        if step == .photos { editor.albumPage = albumPage }
        if step == .studio { albumPage = editor.albumPage }
        if index == .preview {
            previewPage = editor.albumPage
            previewBack = editor.showBack
        }
        step = index
    }
    var body: some View {
        NavigationStack {
            workspaceWithPersistence
            .onChange(of: photos) { _, items in
                guard !items.isEmpty else { return }
                working = true
                Task {
                    defer { working = false; photos = [] }
                    var failed = 0
                    for item in items.prefix(remainingPhotos) {
                        do {
                            guard let data = try await item.loadTransferable(type: Data.self) else {
                                failed += 1
                                continue
                            }
                            try appendPhoto(data)
                        } catch { failed += 1 }
                    }
                    notice = failed == 0 ? nil : String(localized: "有 \(failed) 張照片無法載入，請重新選取。", bundle: EPInterfaceLanguage.bundle)
                }
            }
            .sheet(isPresented: $pickingLocation) {
                EPPrivateLocationPicker(latitude: card.latitude, longitude: card.longitude) { point in
                    location.cancel()
                    card.privateCity = nil
                    card.latitude = point.latitude
                    card.longitude = point.longitude
                }
            }
            .onChange(of: location.coordinate.map { [$0.latitude, $0.longitude] }) { _, _ in
                guard includeCoordinates, let coordinate = location.coordinate else { return }
                card.privateCity = nil
                card.latitude = coordinate.latitude
                card.longitude = coordinate.longitude
            }
            .onDisappear {
                location.cancel()
                audio.cancelPendingRecording()
                audio.stopPlayback()
                Task {
                    await audio.finishRecordingAndWait()
                    audio.finishedRecording = nil
                    guard canAutosave else { return }
                    do { try store.save(card) } catch { store.error = error.localizedDescription }
                }
            }
            .fileImporter(isPresented: $importAudio, allowedContentTypes: [.audio]) { selection in
                Task { await importSound(selection) }
            }
            #if os(iOS)
            .fullScreenCover(isPresented: $camera) {
                EPCamera { data in
                    do {
                        try appendPhoto(data)
                    } catch { notice = error.localizedDescription }
                }
            }
            #endif
        }
        .interactiveDismissDisabled(working || audio.recordingBusy)
        .tint(EPStyle.green)
    }

    private func importSound(_ selection: Result<URL, Error>) async {
        do {
            let url = try selection.get()
            let access = url.startAccessingSecurityScopedResource()
            defer { if access { url.stopAccessingSecurityScopedResource() } }
            working = true
            defer { working = false }
            let destination = newEditorFile("m4a")
            var committed = false
            defer {
                if !committed { store.discardUnusedMedia([destination.lastPathComponent]) }
            }
            let duration = try await audio.importAudio(from: url, to: destination)
            let samples = try await EPAudioAnalysis.waveform(from: destination)
            try Task.checkCancellation()
            guard canAutosave else { return }
            audio.stopPlayback()
            card.audioFile = destination.lastPathComponent
            card.duration = duration
            card.waveform = samples
            card.soundDescription = ""
            committed = true
            notice = String(localized: "已匯入前 \(Int(duration)) 秒。", bundle: EPInterfaceLanguage.bundle)
        } catch { notice = String(localized: "匯入未完成：\(error.localizedDescription)", bundle: EPInterfaceLanguage.bundle) }
    }

    private var workspaceWithPersistence: some View {
        workspace
            .task {
                audio.stopPlayback()
                audio.finishedRecording = { url, duration, samples in
                    guard !discarded else { return }
                    card.audioFile = url.lastPathComponent
                    card.duration = duration
                    card.waveform = samples
                    if card.isDemo {
                        card.isDemo = false
                        card.soundDescription = ""
                    }
                    do { try store.save(card) } catch { notice = error.localizedDescription }
                }
            }
            .onChange(of: card.audioFile) { _, file in
                if file != nil { soundTip.invalidate(reason: .actionPerformed) }
            }
            .task(id: card.audioFile) {
                guard card.waveform.isEmpty, let file = card.audioFile, let url = store.fileURL(file) else { return }
                do {
                    let samples = try await EPAudioAnalysis.waveform(from: url)
                    guard card.audioFile == file, !Task.isCancelled else { return }
                    card.waveform = samples
                } catch is CancellationError { }
                catch {
                    guard !Task.isCancelled, card.audioFile == file else { return }
                    notice = String(localized: "聲音已保留，波形尚未更新：", bundle: EPInterfaceLanguage.bundle) + error.localizedDescription
                }
            }
            .task(id: card) {
                guard canAutosave else { return }
                editor.saving = true
                do {
                    try await Task.sleep(for: .milliseconds(450))
                    guard canAutosave, !Task.isCancelled else { return }
                    try store.save(card)
                    editor.savedAt = .now; editor.saveError = nil; editor.saving = false
                } catch is CancellationError { }
                catch {
                    editor.saveError = error.localizedDescription; editor.saving = false
                    notice = String(localized: "草稿尚未存好：", bundle: EPInterfaceLanguage.bundle) + error.localizedDescription
                }
            }
            .onChange(of: card) { old, value in
                editor.record(old: old, new: value)
                let lastPage = value.albumPhotos?.count ?? 0
                if albumPage > lastPage { albumPage = lastPage }
                if previewPage > lastPage { previewPage = lastPage }
                if editor.albumPage > lastPage { editor.albumPage = lastPage }
                if old.audioFile != value.audioFile && audio.activeFile == old.audioFile {
                    audio.stopPlayback()
                }
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active && includeCoordinates { location.resumeIfNeeded() }
                if phase != .active && canAutosave {
                    if phase == .background { audio.cancelPendingRecording() }
                    audio.finishRecording()
                    do { try store.save(card) } catch { notice = error.localizedDescription }
                }
            }
    }

    private var workspace: some View {
        VStack(spacing: 0) {
            if step == .templates && result == nil {
                ScrollView {
                    if guided {
                        Button(epText("使用推薦模板", "Use recommended template"), systemImage: "sparkles") {
                            card.applyTemplate(.everyday)
                            step = .photos
                        }.buttonStyle(EPPrimaryButton()).guideHighlight(true)
                            .padding(20).frame(maxWidth: 760)
                    }
                    DisclosureGroup(String(localized: "我的模板", bundle: EPInterfaceLanguage.bundle)) {
                        EPSavedDesignControls(library: library, card: $card) { step = .photos }
                        EPInlineDesignActions(card: $card, library: library, notice: $notice)
                        if let notice { Text(notice).font(.caption) }
                    }
                    .padding(.horizontal, 20).frame(maxWidth: 760)
                    EPTemplateCatalog(onSelect: { step = .photos }, card: $card,
                                      imageURL: store.fileURL(card.imageFile), family: $templateFamily)
                    .padding(20).frame(maxWidth: 760).frame(maxWidth: .infinity)
                }
            } else if step == .studio && result == nil {
                templateSection
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        if let saved = result {
                            EPDeliverySuccess(card: saved, store: store) { close() }.frame(minHeight: 600)
                        } else {
                            if step.stage == .content {
                                EPContentTabs(guideTarget: guideTab, selection: step) { index in Task { await selectStep(index) } }
                            }
                            switch step {
                            case .sound: recordingSection
                            case .photos: photoSection
                            case .writing: writingSection
                            case .studio: templateSection
                            default: deliverySection
                            }
                        }
                        if let notice { Text(notice).font(.callout).foregroundStyle(.red).accessibilityIdentifier("composeNotice") }
                        if let error = audio.error { Text(error).font(.callout).foregroundStyle(.red) }
                    }
                    .padding(24).frame(maxWidth: 660).frame(maxWidth: .infinity)
                }
            }
        }
        .background(EPStyle.paper)
        .safeAreaInset(edge: .top) {
            if result == nil {
                VStack(spacing: 0) {
                    EPWorkspaceStages(selection: step) { index in Task { await selectStep(index) } }
                        .disabled(working || (step == .templates && card.design == nil))
                    if guided {
                        EPGuidePrompt(message: guideMessage, step: step) { guided = false }
                            .padding(.horizontal, 16)
                    }
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            if result == nil && step != .templates && step != .studio {
                HStack(spacing: 12) {
                    if step == .photos {
                        Button(String(localized: "加入聲音", bundle: EPInterfaceLanguage.bundle)) {
                            Task { await selectStep(.sound) }
                        }.buttonStyle(EPPrimaryButton(filled: false)).disabled(working)
                        Button(String(localized: "直接寫文字", bundle: EPInterfaceLanguage.bundle)) { Task { await selectStep(.writing) } }.buttonStyle(EPPrimaryButton()).disabled(working).accessibilityIdentifier("composeNext")
                    } else if step == .sound {
                        Button(card.hasSound ? String(localized: "下一步，寫下文字", bundle: EPInterfaceLanguage.bundle) : String(localized: "略過錄音，寫下文字", bundle: EPInterfaceLanguage.bundle)) { Task { await selectStep(.writing) } }
                            .buttonStyle(EPPrimaryButton()).disabled(working).accessibilityIdentifier("composeNext")
                    } else if step == .writing {
                        Button(String(localized: "前往設計", bundle: EPInterfaceLanguage.bundle)) { Task { await selectStep(.studio) } }
                            .buttonStyle(EPPrimaryButton()).disabled(working).accessibilityIdentifier("composeNext")
                    } else {
                        Button { Task { await finish() } } label: {
                            if working { HStack { ProgressView(); Text(String(localized: "正在儲存…", bundle: EPInterfaceLanguage.bundle)) } }
                            else if sealForLater && card.isReady {
                                Label(epText("封存時光膠囊", "Seal time capsule"), systemImage: "lock")
                            }
                            else { Text(card.isReady ? String(localized: "儲存並選擇分享方式", bundle: EPInterfaceLanguage.bundle) : String(localized: "檢查明信片內容", bundle: EPInterfaceLanguage.bundle)) }
                        }
                        .buttonStyle(EPPrimaryButton())
                        .disabled(working || location.locating)
                        .accessibilityIdentifier("finishPostcard")
                    }
                }.guideHighlight(guided && (step.stage != .content || (step == .writing && !needsTitle)))
                .padding(16).background(EPStyle.paper)
            }
        }
        .navigationTitle(result != nil ? String(localized: "作品完成", bundle: EPInterfaceLanguage.bundle) : step == .templates ? String(localized: "挑選模板", bundle: EPInterfaceLanguage.bundle) : step == .studio ? String(localized: "藝術工作室", bundle: EPInterfaceLanguage.bundle) : step == .preview ? String(localized: "預覽作品", bundle: EPInterfaceLanguage.bundle) : String(localized: "製作內容", bundle: EPInterfaceLanguage.bundle))
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            if step == .studio && result == nil {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "下一步", bundle: EPInterfaceLanguage.bundle)) { Task { await selectStep(.preview) } }.disabled(working)
                        .padding(.horizontal, guided ? 8 : 0)
                        .guideHighlight(guided)
                        .accessibilityIdentifier("composeNext")
                }
            }
            ToolbarItem(placement: .cancellationAction) {
                if result == nil {
                    Menu(String(localized: "離開", bundle: EPInterfaceLanguage.bundle)) {
                        Button(card.kind == .draft ? String(localized: "儲存草稿並離開", bundle: EPInterfaceLanguage.bundle) : String(localized: "儲存並離開", bundle: EPInterfaceLanguage.bundle)) {
                            Task { await exitEditor(discard: false) }
                        }
                        if card.kind == .draft {
                            Button(String(localized: "捨棄草稿", bundle: EPInterfaceLanguage.bundle), role: .destructive) { confirmDiscard = true }
                        }
                    }
                    .disabled(working || audio.recordingPhase == .finishing)
                }
            }
        }
        .confirmationDialog(String(localized: "確定捨棄這份草稿？", bundle: EPInterfaceLanguage.bundle), isPresented: $confirmDiscard, titleVisibility: .visible) {
            Button(String(localized: "捨棄草稿", bundle: EPInterfaceLanguage.bundle), role: .destructive) { Task { await exitEditor(discard: true) } }
            Button(String(localized: "繼續編輯", bundle: EPInterfaceLanguage.bundle), role: .cancel) {}
        } message: {
            Text(String(localized: "這份草稿和專屬的照片、錄音會一併刪除，無法復原。", bundle: EPInterfaceLanguage.bundle))
        }
        .alert(String(localized: "無法離開編輯", bundle: EPInterfaceLanguage.bundle), isPresented: Binding(get: { exitError != nil }, set: { if !$0 { exitError = nil } })) {
            Button(String(localized: "好", bundle: EPInterfaceLanguage.bundle)) { exitError = nil }
        } message: { Text(exitError ?? "") }
    }

    private func exitEditor(discard: Bool) async {
        guard !working, result == nil else { return }
        working = true
        defer { working = false }
        audio.cancelPendingRecording()
        await audio.finishRecordingAndWait()
        audio.stopPlayback()
        do {
            if discard {
                guard card.kind == .draft,
                      !store.cards.contains(where: { $0.id == card.id && $0.kind != .draft }) else {
                    throw EPFailure.message(String(localized: "這份作品已完成，不能當作草稿刪除。", bundle: EPInterfaceLanguage.bundle))
                }
                discarded = true
                try store.remove(card)
            } else {
                try store.save(card)
            }
            finishMediaSession()
            close()
        } catch {
            discarded = false
            exitError = error.localizedDescription
        }
    }

    private func selectNocturne(_ track: Nocturne) {
        guard let source = Bundle.main.url(forResource: track.resource, withExtension: "m4a") else {
            notice = String(localized: "找不到內建的蕭邦夜曲。", bundle: EPInterfaceLanguage.bundle)
            return
        }
        do {
            let musicFile: String
            if let cached = musicFiles[track.id], let url = store.fileURL(cached),
               FileManager.default.fileExists(atPath: url.path) {
                musicFile = cached
            } else {
                let destination = newEditorFile("m4a")
                try FileManager.default.copyItem(at: source, to: destination)
                musicFile = destination.lastPathComponent
                musicFiles[track.id] = musicFile
            }
            audio.stopPlayback()
            showTrim = false
            confirmRerecord = false
            if previousSound == nil { previousSound = card }
            selectedNocturne = track
            card.audioFile = musicFile
            card.duration = 45
            card.waveform = []
            card.soundDescription = String(localized: "蕭邦夜曲 \(track.title) · \(track.pianist)", bundle: EPInterfaceLanguage.bundle)
            card.isDemo = false
        } catch {
            notice = String(localized: "無法加入夜曲：\(error.localizedDescription)", bundle: EPInterfaceLanguage.bundle)
        }
    }

    private func restoreSound() {
        guard let original = previousSound else { return }
        audio.stopPlayback()
        showTrim = false
        card.audioFile = original.audioFile
        card.duration = original.duration
        card.waveform = original.waveform
        card.soundDescription = original.soundDescription
        card.isDemo = original.isDemo
        selectedNocturne = nil
        previousSound = nil
    }

    private var recordingSection: some View {
        VStack(alignment: .leading, spacing: 24) {
            if !guided && card.audioFile == nil && !audio.recordingBusy {
                TipView(soundTip)
            }
            EPSectionTitle(title: String(localized: "加入聲音（選填）", bundle: EPInterfaceLanguage.bundle), subtitle: String(localized: "可以自己錄音，或選用蕭邦的鋼琴曲。", bundle: EPInterfaceLanguage.bundle))
            Menu {
                ForEach(Nocturne.all) { track in
                    Button {
                        selectNocturne(track)
                    } label: {
                        if selectedNocturne?.id == track.id {
                            Label(track.title, systemImage: "checkmark")
                        } else {
                            Text(track.title)
                        }
                    }
                }
            } label: {
                Label(String(localized: "選擇蕭邦夜曲（共 21 首）", bundle: EPInterfaceLanguage.bundle), systemImage: "music.note.list")
            }
            .buttonStyle(.borderedProminent)
            .foregroundStyle(EPStyle.paper)
            .disabled(working || audio.recordingBusy)
            if let selectedNocturne {
                Text(selectedNocturne.title).font(.headline)
                Text(selectedNocturne.pianist + " · " + EPTime.string(card.duration)).font(.caption).foregroundStyle(EPStyle.muted)
                Button(String(localized: "切回錄音", bundle: EPInterfaceLanguage.bundle), systemImage: "mic", action: restoreSound)
                    .buttonStyle(.bordered)
            } else {
                EPRecordingPanel(
                    phase: audio.recordingPhase == .idle && card.audioFile != nil ? .ready : audio.recordingPhase == .ready && card.audioFile == nil ? .idle : audio.recordingPhase,
                    duration: audio.recordingBusy ? audio.elapsed : card.duration,
                    samples: audio.recording ? audio.levels : card.waveform,
                    inputLevel: audio.recording ? audio.inputLevel : 0,
                    inputName: audio.inputName, hint: card.audioFile != nil || audio.recordingBusy ? audio.signalHint : nil,
                    guided: guided && (needsSound || audio.recording),
                    errorMessage: audio.error,
                    record: {
                        if card.audioFile != nil { confirmRerecord = true }
                        else { Task { await audio.startRecording(to: newEditorFile("m4a")) } }
                    }, stop: { audio.finishRecording() }, cancel: { audio.cancelPendingRecording() })
                #if os(iOS)
                if audio.microphoneDenied {
                    Button(String(localized: "開啟麥克風設定", bundle: EPInterfaceLanguage.bundle), systemImage: "gearshape") {
                        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                    }
                }
                #endif
                if confirmRerecord {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(String(localized: "錄好新片段後，才會取代這張草稿的聲音。", bundle: EPInterfaceLanguage.bundle))
                        HStack {
                            Button(String(localized: "開始重新錄音", bundle: EPInterfaceLanguage.bundle)) {
                                confirmRerecord = false
                                Task { await audio.startRecording(to: newEditorFile("m4a")) }
                            }.buttonStyle(.borderedProminent)
                            Button(String(localized: "保留原片段", bundle: EPInterfaceLanguage.bundle)) { confirmRerecord = false }.buttonStyle(.bordered)
                        }
                    }.epPanel()
                }
                Text(String(localized: "錄製他人聲音前，請先取得同意。", bundle: EPInterfaceLanguage.bundle)).font(.caption).foregroundStyle(EPStyle.muted)
            }
            if card.audioFile != nil {
                EPPlayerView(card: card, store: store, audio: audio)
                Button(String(localized: "移除聲音", bundle: EPInterfaceLanguage.bundle), systemImage: "trash", role: .destructive) {
                    selectedNocturne = nil
                    previousSound = nil
                    audio.stopPlayback()
                    showTrim = false
                    card.audioFile = nil
                    card.duration = 0
                    card.waveform = []
                    card.soundDescription = ""
                }.disabled(working || audio.recordingBusy)
                Button(epText("裁切、音量與降噪", "Trim, volume and noise control"), systemImage: "slider.horizontal.3") { audio.stopPlayback(); showTrim = true }
                    .disabled(card.duration < 2 || audio.recordingBusy)
            }
            if showTrim {
                EPInlineTrimPanel(card: card, store: store, audio: audio, save: { original, destination, inspection in
                    guard canAutosave, showTrim, card.audioFile == original else {
                        store.discardUnusedMedia([destination.lastPathComponent])
                        return
                    }
                    sessionMedia.insert(destination.lastPathComponent)
                    card.audioFile = destination.lastPathComponent
                    card.duration = inspection.duration
                    card.waveform = inspection.waveform
                    showTrim = false
                }, cancel: { showTrim = false }, working: $working).id(card.audioFile)
            }
            if previousSound == nil {
                Button(String(localized: "匯入現有音訊", bundle: EPInterfaceLanguage.bundle), systemImage: "square.and.arrow.down") { audio.stopPlayback(); importAudio = true }
                    .disabled(audio.recordingBusy || working)
                Text(String(localized: "匯入檔案會轉成 M4A，最長保留前 60 秒。", bundle: EPInterfaceLanguage.bundle)).font(.caption).foregroundStyle(EPStyle.muted)
            }
        }
    }

    private func writeCover(_ data: Data) throws -> String {
        let url = newEditorFile("jpg")
        try data.write(to: url, options: .atomic)
        return url.lastPathComponent
    }

    private func appendPhoto(_ data: Data) throws {
        guard remainingPhotos > 0 else { return }
        if card.imageFile == nil {
            card.imageFile = try writeCover(EPImages.jpeg(data))
        } else {
            var album = card.albumPhotos ?? []
            album.append(try EPPhotoPalette.thumbnail(data))
            card.albumPhotos = album
        }
        showBack = false
    }

    private func editPhoto(makeCover: Bool) {
        var album = card.albumPhotos ?? []
        var updated = card
        var crops = card.extraCrops
        var coverDesign = card.cardDesign
        do {
            if albumPage == 0 {
                let nextCrop = crops.isEmpty ? EPPhotoCrop() : crops.removeFirst()
                nextCrop.apply(to: &coverDesign)
                updated.imageFile = album.isEmpty ? nil : try writeCover(album.removeFirst())
            } else if album.indices.contains(albumPage - 1) {
                if makeCover {
                    guard let url = store.fileURL(card.imageFile) else { return }
                    let old = try Data(contentsOf: url, options: .mappedIfSafe)
                    updated.imageFile = try writeCover(album[albumPage - 1])
                    album[albumPage - 1] = old
                    crops[albumPage - 1].apply(to: &coverDesign)
                    crops[albumPage - 1] = EPPhotoCrop(card.cardDesign)
                } else {
                    album.remove(at: albumPage - 1)
                    crops.remove(at: albumPage - 1)
                }
            }
            if updated.imageFile == nil { updated.usePhotoStamp = nil }
            updated.design = coverDesign
            updated.albumCrops = crops.isEmpty ? nil : crops
            let nextPage = makeCover ? 0 : min(albumPage, album.count)
            editor.albumPage = nextPage
            previewPage = nextPage
            updated.albumPhotos = album.isEmpty ? nil : album
            card = updated
            albumPage = nextPage
        } catch { notice = error.localizedDescription }
    }

    private var photoSection: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                Label(card.template.title, systemImage: "rectangle.stack").font(.headline)
                Spacer()
                Button(String(localized: "更換模板", bundle: EPInterfaceLanguage.bundle)) { Task { await selectStep(.templates) } }.disabled(working)
            }
            if !editor.past.isEmpty || !editor.future.isEmpty {
                HStack {
                    Button(epText("復原", "Undo"), systemImage: "arrow.uturn.backward") {
                        if let previous = editor.undo(current: card) { card = previous }
                    }.disabled(editor.past.isEmpty)
                    Button(epText("重做", "Redo"), systemImage: "arrow.uturn.forward") {
                        if let next = editor.redo(current: card) { card = next }
                    }.disabled(editor.future.isEmpty)
                    Spacer()
                    if card.imageFile != nil {
                        Text("\(albumPage + 1) / \(1 + (card.albumPhotos?.count ?? 0))")
                            .font(.caption.monospacedDigit())
                    }
                }.disabled(working || audio.recordingBusy)
            }
            PhotosPicker(selection: $photos, maxSelectionCount: max(1, remainingPhotos), selectionBehavior: .ordered, matching: .images) {
                Label(card.imageFile == nil ? String(localized: "從相簿選擇照片", bundle: EPInterfaceLanguage.bundle) : String(localized: "加入更多照片", bundle: EPInterfaceLanguage.bundle), systemImage: "photo.stack")
            }.buttonStyle(EPPrimaryButton())
            .guideHighlight(guided && card.imageFile == nil)
            .disabled(working || remainingPhotos == 0)
            Text(String(localized: "可依序選取最多 \(EPCard.photoLimit) 張，共用同一個相框。左右滑動相框可換照片。", bundle: EPInterfaceLanguage.bundle))
                .font(.caption).foregroundStyle(EPStyle.muted)
            #if os(iOS)
            EPCameraButton(presented: $camera).disabled(working || remainingPhotos == 0)
            #endif
            EPDigitalPostcard(card: card, imageURL: store.fileURL(card.imageFile), back: $showBack, page: $albumPage, audio: audio, audioURL: store.fileURL(card.audioFile))
            if card.imageFile != nil && !showBack {
                EPPhotoFinishing(card: $card, url: store.fileURL(card.imageFile))
                ViewThatFits(in: .horizontal) {
                    HStack { photoActions }
                    VStack(alignment: .leading) { photoActions }
                }.buttonStyle(.bordered).disabled(working)
            }
        }
    }

    @ViewBuilder private var photoActions: some View {
        if albumPage > 0 {
            Button(String(localized: "移到第一張", bundle: EPInterfaceLanguage.bundle)) { editPhoto(makeCover: true) }
        }
        Button(String(localized: "移除這張照片", bundle: EPInterfaceLanguage.bundle), role: .destructive) { editPhoto(makeCover: false) }
    }

    private var writingSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            EPSectionTitle(title: String(localized: "寫下這一刻。", bundle: EPInterfaceLanguage.bundle), subtitle: String(localized: "標題顯示在正面，收件人、內文與署名會寫在背面。", bundle: EPInterfaceLanguage.bundle))
            TextField(epText("標題", "Title"), text: limited(\.title, count: 40), prompt: Text(epText("標題", "Title")).foregroundColor(EPStyle.muted))
                .textFieldStyle(.roundedBorder).accessibilityIdentifier("postcardTitle")
                .guideHighlight(guided && needsTitle)
            Text(epText("可稍後補上標題", "You can add a title later") + " · \(card.title.count)/40")
                .font(.caption).foregroundStyle(EPStyle.muted)
            HStack {
                TextField(String(localized: "To. 想收到的人", bundle: EPInterfaceLanguage.bundle), text: limited(\.recipient, count: 20))
                TextField(String(localized: "From. 你的暱稱", bundle: EPInterfaceLanguage.bundle), text: limited(\.sender, count: 20))
            }.textFieldStyle(.roundedBorder)
            TextEditor(text: limited(\.message, count: 500))
                .frame(minHeight: 160).scrollContentBackground(.hidden).padding(10)
                .foregroundStyle(colorScheme == .dark ? Color.white : Color.black)
                .background(colorScheme == .dark ? Color.black : Color.white, in: RoundedRectangle(cornerRadius: 12))
                .overlay {
                    RoundedRectangle(cornerRadius: 12)
                        .strokeBorder(colorScheme == .dark ? Color.white.opacity(0.35) : EPStyle.line)
                        .allowsHitTesting(false)
                }
                .accessibilityLabel(String(localized: "明信片內文", bundle: EPInterfaceLanguage.bundle))
            DisclosureGroup(String(localized: "預覽明信片背面", bundle: EPInterfaceLanguage.bundle)) {
                EPPostcardSides(card: card, back: true) {
                    EPPostcardFront(card: card, imageURL: store.fileURL(card.imageFile))
                }.padding(.vertical, 12)
            }
            Text("\(card.message.count) / 500").font(.caption.monospacedDigit()).foregroundStyle(card.message.count >= 480 ? Color.primary : Color.secondary).frame(maxWidth: .infinity, alignment: .trailing)
            EPPlaceEntry(place: limited(\.place, count: 40)) { point in
                location.cancel()
                includeCoordinates = true
                card.privateCity = nil
                card.latitude = point.latitude
                card.longitude = point.longitude
            }
            Picker(String(localized: "分類", bundle: EPInterfaceLanguage.bundle), selection: $card.category) { ForEach(EPCard.categories, id: \.self) { Text(EPInterfaceLabel.title($0)).tag($0) } }
            if card.hasSound {
                TextField(String(localized: "聲音描述（選填）", bundle: EPInterfaceLanguage.bundle), text: limited(\.soundDescription, count: 200)).textFieldStyle(.roundedBorder)
            }
            if !includeCoordinates {
                Button(String(localized: "用 GPS 取得目前位置", bundle: EPInterfaceLanguage.bundle), systemImage: "location.fill") {
                    includeCoordinates = true
                    location.locate()
                }.buttonStyle(.bordered)
            }
            Toggle(String(localized: "在私人回憶地圖留下位置", bundle: EPInterfaceLanguage.bundle), isOn: Binding(
                get: { includeCoordinates },
                set: { enabled in
                    includeCoordinates = enabled
                    if enabled {
                        location.locate()
                    } else {
                        location.cancel()
                        card.privateCity = nil
                        card.latitude = nil
                        card.longitude = nil
                    }
                }
            ))
            if location.locating { ProgressView(location.waitingForPermission ? String(localized: "等待定位授權…", bundle: EPInterfaceLanguage.bundle) : String(localized: "正在尋找位置…", bundle: EPInterfaceLanguage.bundle)) }
            if includeCoordinates {
                Button(String(localized: "在地圖上選點", bundle: EPInterfaceLanguage.bundle), systemImage: "map") { pickingLocation = true }
                    .buttonStyle(.bordered)
                if let latitude = card.latitude, let longitude = card.longitude {
                    EPRecordedLocation(latitude: latitude, longitude: longitude, place: limited(\.place, count: 40), city: $card.privateCity)
                    Label(String(localized: "已記錄位置  \(latitude.formatted(.number.precision(.fractionLength(5)))), \(longitude.formatted(.number.precision(.fractionLength(5))))", bundle: EPInterfaceLanguage.bundle), systemImage: "mappin.circle.fill")
                        .font(.caption)
                }
                if let error = location.error { Text(error).font(.caption).foregroundStyle(.red) }
                if !location.locating {
                    Button(String(localized: "重新定位", bundle: EPInterfaceLanguage.bundle), systemImage: "location") { location.locate() }
                    #if os(iOS)
                    if location.denied {
                        Button(String(localized: "開啟定位設定", bundle: EPInterfaceLanguage.bundle)) {
                            if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                        }
                    }
                    #endif
                }
            }
            Text(String(localized: "分享的版本不包含 GPS 座標，只保留你填寫的地點名稱。", bundle: EPInterfaceLanguage.bundle))
                .font(.caption).foregroundStyle(EPStyle.muted)
        }
    }

    private var templateSection: some View {
        EPDesignStudio(card: $card, imageURL: store.fileURL(card.imageFile), session: editor)
    }

    private var deliverySection: some View {
        VStack(alignment: .leading, spacing: 20) {
            EPDigitalPostcard(card: card, imageURL: store.fileURL(card.imageFile), back: $previewBack, page: $previewPage, audio: audio, audioURL: store.fileURL(card.audioFile))
            if location.locating {
                ProgressView(String(localized: "正在取得私人位置…", bundle: EPInterfaceLanguage.bundle))
                Button(String(localized: "略過定位", bundle: EPInterfaceLanguage.bundle)) {
                    location.cancel()
                    includeCoordinates = false
                    card.privateCity = nil
                    card.latitude = nil
                    card.longitude = nil
                }
            } else if includeCoordinates && card.latitude == nil {
                Text(String(localized: "尚未取得位置，可回到文字頁重新定位，或直接完成。", bundle: EPInterfaceLanguage.bundle)).font(.caption)
            }
            Toggle(isOn: capsuleToggle) {
                Label(epText("時光膠囊", "Time capsule"), systemImage: "clock.badge.checkmark")
            }
            if sealForLater {
                DatePicker(epText("開封時間", "Open on"), selection: capsuleDate, in: min(unlockDate, Date.now)...)
                if unlockDate <= .now {
                    Text(epText("草稿原訂時間已過，請重新選擇。", "The saved date has passed. Choose a new time."))
                        .foregroundStyle(.red)
                }
                Text(epText("到期前無法閱讀或分享，請確認日期。", "Reading and sharing are disabled until this date."))
                    .font(.footnote).foregroundStyle(.secondary)
            } else {
                Label(epText("儲存到本機收藏", "Save to collection"), systemImage: "heart")
            }
            if !card.isReady {
                Text(String(localized: "請確認已填寫標題，若有錄音需滿一秒。想稍後再做，可點「離開」儲存草稿。", bundle: EPInterfaceLanguage.bundle)).font(.caption).foregroundStyle(.red)
            }
        }
    }

    private func limited(_ keyPath: WritableKeyPath<EPCard, String>, count: Int) -> Binding<String> {
        Binding(get: { card[keyPath: keyPath] }, set: { card[keyPath: keyPath] = String($0.prefix(count)) })
    }

    private func finish() async {
        guard !working else { return }
        working = true
        defer { working = false }
        await audio.finishRecordingAndWait()
        audio.stopPlayback()
        guard card.isReady else {
            step = card.hasSound && needsSound ? .sound : .writing
            return
        }

        notice = nil
        submitting = true
        defer { submitting = false }
        do {
            guard !sealForLater || unlockDate > .now else {
                notice = epText("請選未來的開封時間。", "Choose a future date.")
                return
            }
            if card.waveform.isEmpty, let file = card.audioFile, let url = store.fileURL(file) {
                let samples = try await EPAudioAnalysis.waveform(from: url)
                guard card.audioFile == file, !Task.isCancelled else { return }
                card.waveform = samples
            }
            let outcome = try await deliveryCoordinator.complete(card, choice: sealForLater ? .future : .privateMemory, unlockAt: unlockDate)
            card = outcome.source; result = outcome.saved; notice = outcome.notice
            finishMediaSession()
        } catch {
            notice = error.localizedDescription
        }
    }

}


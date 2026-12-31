import SwiftUI
import UniformTypeIdentifiers
import CoreImage.CIFilterBuiltins

struct EPDetailView: View {
    @Environment(\.locale) private var interfaceLocale
    let initial: EPCard
    let store: EPStore
    let audio: EPAudio
    var onClose: (() -> Void)? = nil
    @State private var opening = false
    @State private var back = false
    @State private var albumPage = 0
    @State private var message: String?
    @State private var composer: EPCard?
    @State private var confirmDelete = false
    @State private var exportDocument: EPArchiveDocument?
    @State private var exporting = false
    @State private var exportingImage = false
    #if os(iOS)
    @State private var film: EPFilmFile?
    @State private var makingFilm = false
    @State private var savingFilm = false
    #endif
    @State private var preparingHTML = false
    @State private var imageDocument: EPCardImageDocument?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private func close() { if let onClose { onClose() } else { dismiss() } }

    private var card: EPCard { store.cards.first(where: { $0.id == initial.id }) ?? initial }
    private var needsEnvelope: Bool { (card.kind == .received || card.receiptId?.hasPrefix("google-") == true) && card.openedAt == nil }

    var body: some View {
        Group {
            if let draft = composer {
                EPComposeView(card: draft, store: store, audio: audio, onClose: { composer = nil })
            } else {
                NavigationStack {
                    TimelineView(.periodic(from: .now, by: 30)) { timeline in
                        ScrollView {
                            VStack(alignment: .leading, spacing: 24) {
                                if card.kind == .capsule, let date = card.unlockAt, date > timeline.date {
                                    EPEnvelope(sender: String(localized: "過去的自己", bundle: EPInterfaceLanguage.bundle)).padding(.vertical, 28)
                                    Text(String(localized: "留給未來的一封信。", bundle: EPInterfaceLanguage.bundle)).font(.system(.title2, design: .serif))
                                    Text(String(localized: "開封日期：\(date.formatted(Date.FormatStyle(date: .abbreviated, time: .shortened).locale(interfaceLocale)))", bundle: EPInterfaceLanguage.bundle)).foregroundStyle(EPStyle.muted)
                                    Text(date, style: .timer).font(.title2.monospacedDigit())
                                } else if needsEnvelope {
                                    EPWaxLetter(card: card, url: store.fileURL(card.imageFile), opening: opening)
                                    Text(String(localized: "遠方的心意，抵達了。", bundle: EPInterfaceLanguage.bundle)).font(.system(.title2, design: .serif))
                                    Text(String(localized: "先找個安靜的地方，再打開這封信。", bundle: EPInterfaceLanguage.bundle)).foregroundStyle(EPStyle.muted)
                                    Button(String(localized: "開封明信片", bundle: EPInterfaceLanguage.bundle), systemImage: "envelope.open") {
                                        if reduceMotion { open() } else { opening = true }
                                    }
                                        .disabled(opening)
                                        .task(id: opening) {
                                            guard opening else { return }
                                            do { try await Task.sleep(for: .milliseconds(1250)) } catch { return }
                                            opening = false
                                            open()
                                        }
                                        .buttonStyle(EPPrimaryButton()).accessibilityIdentifier("openEnvelope")
                                } else {
                                    postcardContent.transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                                }
                                if let message { Text(message).font(.callout).foregroundStyle(EPStyle.muted) }
                                if let error = audio.error { Text(error).font(.caption).foregroundStyle(.red) }
                            }
                            .padding(24).frame(maxWidth: 660).frame(maxWidth: .infinity)
                        }
                        .background(EPStyle.paper)
                    }
                    .navigationTitle(card.kind == .received ? String(localized: "收到的心意", bundle: EPInterfaceLanguage.bundle) : String(localized: "聲音明信片", bundle: EPInterfaceLanguage.bundle))
                    #if os(iOS)
                    .navigationBarTitleDisplayMode(.inline)
                    #endif
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) { Button(String(localized: "完成", bundle: EPInterfaceLanguage.bundle)) { close() } }
                        ToolbarItem(placement: .primaryAction) {
                            Menu {
                                if card.kind == .memory || card.kind == .capsule {
                                    Toggle(isOn: Binding(get: { card.widgetAllowed != false }, set: { allowed in
                                        var updated = card
                                        updated.widgetAllowed = allowed
                                        do { try store.save(updated) } catch { message = error.localizedDescription }
                                    })) { Label(epText("顯示於每日回憶", "Show in Daily Memory"), systemImage: "rectangle.on.rectangle") }
                                }
                                Button(card.favorite ? String(localized: "取消最愛", bundle: EPInterfaceLanguage.bundle) : String(localized: "加入最愛", bundle: EPInterfaceLanguage.bundle), systemImage: card.favorite ? "heart.slash" : "heart") {
                                    do { try store.toggleFavorite(card) } catch { message = error.localizedDescription }
                                }
                                if !card.isLocked && !needsEnvelope {
                                    Button(String(localized: "匯出 HTML 網頁", bundle: EPInterfaceLanguage.bundle), systemImage: "globe") { preparingHTML = true }
                                        .disabled(card.needsMediaDownload || preparingHTML)
                                    #if os(iOS)
                                    Button(epText("匯出 MP4 影片","Export MP4"),systemImage:"film") { makingFilm=true }
                                        .disabled(card.needsMediaDownload || makingFilm)
                                    #endif
                                    Button(String(localized: "匯出正面圖片", bundle: EPInterfaceLanguage.bundle), systemImage: "photo") { exportImage(back: false) }
                                        .disabled(card.needsMediaDownload)
                                    Button(String(localized: "匯出背面圖片", bundle: EPInterfaceLanguage.bundle), systemImage: "text.rectangle") { exportImage(back: true) }
                                        .disabled(card.needsMediaDownload)
                                    Button(String(localized: "匯出明信片檔案", bundle: EPInterfaceLanguage.bundle), systemImage: "square.and.arrow.up") { exportCard() }
                                }
                                if !card.isLocked && !needsEnvelope && (card.kind == .memory || card.kind == .draft) {
                                    Button(String(localized: "編輯副本", bundle: EPInterfaceLanguage.bundle), systemImage: "pencil") { makeCopy() }
                                }
                                Button(String(localized: "刪除本機收藏", bundle: EPInterfaceLanguage.bundle), systemImage: "trash", role: .destructive) { confirmDelete = true }
                            } label: { Image(systemName: "ellipsis.circle") }
                            .accessibilityLabel(String(localized: "明信片更多操作", bundle: EPInterfaceLanguage.bundle))
                        }
                    }
                    .sensoryFeedback(.selection, trigger: card.favorite)
                    .onDisappear { audio.stopPlayback() }
                    #if os(iOS)
                    .overlay {
                        if makingFilm {
                            VStack {
                                ProgressView(epText("製作影片中","Making video"))
                                Button(epText("取消","Cancel")) { makingFilm=false }
                            }.padding(24).background(.regularMaterial,in:RoundedRectangle(cornerRadius:16))
                        }
                    }
                    .task(id:makingFilm) {
                        guard makingFilm else { return }
                        do {
                            let file=try await EPFilm.make(card,store:store)
                            try Task.checkCancellation()
                            film=file
                            savingFilm=true
                        } catch { if !Task.isCancelled { message=error.localizedDescription } }
                        if !Task.isCancelled { makingFilm=false }
                    }
                    .fileExporter(isPresented:$savingFilm,document:film,contentType:.mpeg4Movie,defaultFilename:"EchoPost") { result in
                        film=nil
                        if case .failure(let error)=result { message=error.localizedDescription }
                    }
                    #endif
                    .modifier(EPHTMLExporter(card: card, store: store, preparing: $preparingHTML))
                    .fileExporter(isPresented: $exporting, document: exportDocument, contentType: .json, defaultFilename: "EchoPost-\(card.displayTitle)") { result in
                        if case .failure(let error) = result { message = error.localizedDescription }
                    }
                    .fileExporter(isPresented: $exportingImage, document: imageDocument, contentType: .png, defaultFilename: "EchoPost-卡片圖片") { result in
                        if case .failure(let error) = result { message = error.localizedDescription }
                    }
                    .confirmationDialog(String(localized: "確定刪除這份本機收藏？", bundle: EPInterfaceLanguage.bundle), isPresented: $confirmDelete, titleVisibility: .visible) {
                        Button(String(localized: "刪除本機收藏", bundle: EPInterfaceLanguage.bundle), role: .destructive) {
                            do { try store.remove(card); close() } catch { message = error.localizedDescription }
                        }
                    }
                }
            }
        }
        .tint(EPStyle.green)
    }

    private var postcardContent: some View {
        VStack(alignment: .leading, spacing: 22) {
            EPDigitalPostcard(card: card, imageURL: store.fileURL(card.imageFile), back: $back, page: $albumPage, audio: audio, audioURL: store.fileURL(card.audioFile))
            if card.needsMediaDownload {
                Text(epText("此裝置缺少這張舊明信片的媒體，請從備份還原。", "Media for this older postcard is missing. Restore it from a backup."))
                    .font(.footnote).foregroundStyle(.secondary)
            }
            if card.isDemo {
                Text(String(localized: "這是離線示範，使用程式合成的環境聲與公有領域畫作背景。", bundle: EPInterfaceLanguage.bundle)).font(.caption).foregroundStyle(EPStyle.muted)
            }
            if !card.isLocked && !card.needsMediaDownload {
                EPGoogleSendButton(store: store, card: card)
                    .buttonStyle(EPPrimaryButton(filled: false))
                Button(String(localized: "匯出 HTML 網頁", bundle: EPInterfaceLanguage.bundle), systemImage: "globe") { preparingHTML = true }
                    .buttonStyle(EPPrimaryButton(filled: false))
                    .disabled(preparingHTML)
            }
        }
    }

    private func open() {
        if !reduceMotion { EPPaperSound.play() }
        var updated = card
        updated.openedAt = .now
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.45)) {
            do { try store.save(updated) } catch { message = error.localizedDescription }
        }
    }

    private func makeCopy() {
        audio.stopPlayback()
        var draft = card
        draft.id = UUID().uuidString
        draft.kind = .draft
        draft.createdAt = .now
        draft.unlockAt = nil
        draft.shareId = nil; draft.shareCode = nil; draft.receiptId = nil; draft.versionId = nil
        draft.accountId = nil; draft.openedAt = nil; draft.deliveryStatus = ""; draft.favorite = false
        composer = draft
    }

    private func exportImage(back: Bool) {
        do {
            imageDocument = try EPCardImageDocument(card: card, imageURL: store.fileURL(card.imageFile), back: back, albumPage: albumPage)
            exportingImage = true
        } catch { message = error.localizedDescription }
    }

    private func exportCard() {
        do {
            exportDocument = try EPArchiveDocument(card: card, store: store)
            exporting = true
        } catch { message = error.localizedDescription }
    }
}


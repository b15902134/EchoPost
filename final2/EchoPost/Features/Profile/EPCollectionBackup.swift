import SwiftUI
import UniformTypeIdentifiers

private struct EPBackupFile: Transferable {
    let url: URL
    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .data) { SentTransferredFile($0.url) }
    }
}

struct EPCollectionBackup: View {
    let store: EPStore
    @State private var file: EPBackupFile?
    @State private var exporting = false
    @State private var importing = false
    @State private var message = ""
    @State private var operation: Task<Void, Never>?
    @State private var progress = EPStore.BackupProgress()
    @State private var restoring = false
    @State private var cancelling = false

    private var working: Bool { operation != nil }

    var body: some View {
        let count = store.backupCards.count
        Form {
            if working {
                Section {
                    ProgressView(value: progress.fraction) {
                        Text(restoring ? epText("正在還原", "Restoring") : epText("準備備份", "Preparing backup"))
                    } currentValueLabel: {
                        Text(progress.fraction.formatted(.percent.precision(.fractionLength(0))))
                    }
                    Text(EPInterfaceLanguage.postcardCount(progress.processed))
                        .font(.footnote.monospacedDigit())
                    Button(cancelling ? epText("正在取消…", "Cancelling…") : epText("取消", "Cancel"), role: .cancel) {
                        cancelling = true
                        operation?.cancel()
                    }.disabled(cancelling)
                }
            }
            if !message.isEmpty { Text(message) }
            Section {
                LabeledContent(epText("可備份作品", "Available to back up"), value: String(count))
                Text(epText("備份包含收藏、草稿、封存內容、錄音、照片及私人座標。檔案未加密，請存放在安全位置。", "Includes saved cards, drafts, sealed letters, audio, photos and private coordinates. Store this unencrypted file securely."))
                Button(epText("匯出全部收藏", "Export collection"), systemImage: "square.and.arrow.up") {
                    start(restoring: false) {
                        let url = try await store.makeBackup { progress = $0 }
                        file = EPBackupFile(url: url)
                        exporting = true
                    }
                }.disabled(working || count == 0)
            }
            Section {
                Text(epText("還原時會檢查新版備份的完整性，並略過已存在的作品。舊版備份也能匯入。", "Restore verifies new backups and skips existing postcards. Older backups are also supported."))
                Button(epText("從備份還原", "Restore backup"), systemImage: "square.and.arrow.down") { importing = true }.disabled(working)
            }
        }
        .onDisappear { operation?.cancel() }
        .navigationTitle(epText("離線備份", "Offline backup"))
        .fileExporter(isPresented: $exporting, item: file, contentTypes: [.data], defaultFilename: "EchoPost.epbackup") { result in
            if case .failure(let error) = result { message = error.localizedDescription }
            else { message = epText("備份完成。", "Backup exported.") }
            clean()
        } onCancellation: { clean() }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.data]) { result in
            start(restoring: true) {
                let url = try result.get()
                let scoped = url.startAccessingSecurityScopedResource()
                defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                let imported = try await store.restoreBackup(url) { progress = $0 }
                message = epText("已新增 \(imported) 張，略過 \(progress.skipped) 張重複作品。",
                                 "Imported \(imported). Skipped \(progress.skipped) duplicates.")
            }
        }
    }

    private func start(restoring: Bool, action: @escaping @MainActor () async throws -> Void) {
        guard !working else { return }
        self.restoring = restoring
        progress = EPStore.BackupProgress()
        cancelling = false
        message = ""
        operation = Task {
            defer { operation = nil }
            do {
                try await action()
            } catch is CancellationError {
                message = epText("已取消，原有收藏未變更。", "Cancelled. Your collection is unchanged.")
            } catch CocoaError.fileReadCorruptFile {
                message = epText("備份不完整或已損壞，未匯入任何作品。", "This backup is incomplete or damaged. Nothing was imported.")
            } catch {
                message = error.localizedDescription
            }
        }
    }

    private func clean() {
        if let file { try? FileManager.default.removeItem(at: file.url) }
        file = nil
    }
}

import SwiftUI
import UniformTypeIdentifiers
import CoreImage.CIFilterBuiltins

enum EPDeliveryStatus {
    static func text(_ card: EPCard) -> String {
        switch card.deliveryStatus {
        case "uploading": String(localized: "待完成寄件", bundle: EPInterfaceLanguage.bundle)
        case "failed": String(localized: "尚未寄出，可重試", bundle: EPInterfaceLanguage.bundle)
        case "claimed": String(localized: "已領取", bundle: EPInterfaceLanguage.bundle)
        case "opened": String(localized: "已開封", bundle: EPInterfaceLanguage.bundle)
        case "cancelled": String(localized: "已取消", bundle: EPInterfaceLanguage.bundle)
        case "active": (card.expiresAt ?? .distantFuture) < .now ? String(localized: "已過期", bundle: EPInterfaceLanguage.bundle) : String(localized: "等待領取", bundle: EPInterfaceLanguage.bundle)
        default: String(localized: "尚未寄出", bundle: EPInterfaceLanguage.bundle)
        }
    }
}

private struct EPSharedCard: Transferable {
    let data: Data
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .json) { $0.data }
            .suggestedFileName("EchoPost.json")
    }
}

struct EPDeliverySuccess: View {
    let card: EPCard
    let store: EPStore
    @State private var preparingHTML = false
    @State private var archive: EPSharedCard?
    @State private var cover: Image?
    @State private var exportError: String?
    let done: () -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: "checkmark.circle.fill")
                .font(.largeTitle).foregroundStyle(EPStyle.green)
                .opacity(appeared ? 1 : 0)
            Text(String(localized: "已儲存到收藏", bundle: EPInterfaceLanguage.bundle))
                .font(.system(.title2, design: .serif))
            Text(String(localized: "作品已保存在這台裝置，隨時可以從收藏再次開啟。", bundle: EPInterfaceLanguage.bundle))
                .font(.callout).foregroundStyle(EPStyle.muted).multilineTextAlignment(.center)
            if card.isLocked, let date = card.unlockAt {
                Label(date.formatted(), systemImage: "lock.fill")
                Text(date, style: .timer).monospacedDigit()
            }
            if !card.isLocked && !card.needsMediaDownload {
                Button(preparingHTML ? String(localized: "正在製作網頁…", bundle: EPInterfaceLanguage.bundle) : String(localized: "匯出 HTML 網頁", bundle: EPInterfaceLanguage.bundle), systemImage: "globe") {
                    preparingHTML = true
                }.disabled(preparingHTML)
                Text(String(localized: "用瀏覽器離線開啟。檔案包含正反面、所有照片頁及已加入的錄音，請只分享給信任的人。", bundle: EPInterfaceLanguage.bundle))
                    .font(.caption).foregroundStyle(EPStyle.muted)
            }
            if card.kind == .memory {
                EPGoogleSendButton(store: store, card: card)
                if let cover {
                    ShareLink(item: cover, preview: SharePreview(card.displayTitle, image: cover)) {
                        Label(String(localized: "分享封面圖片", bundle: EPInterfaceLanguage.bundle), systemImage: "photo")
                    }
                }
                if let archive {
                    ShareLink(item: archive, preview: SharePreview(card.displayTitle)) {
                        Label(String(localized: "分享完整明信片", bundle: EPInterfaceLanguage.bundle), systemImage: "square.and.arrow.up")
                    }
                    Text(String(localized: "完整檔案包含正反面及已加入的照片和錄音，對方可在 EchoPost 匯入。", bundle: EPInterfaceLanguage.bundle))
                        .font(.caption).foregroundStyle(EPStyle.muted)
                }
                if let exportError { Text(exportError).font(.caption) }
            }
            Spacer()
            Button(String(localized: "完成", bundle: EPInterfaceLanguage.bundle)) { done() }.buttonStyle(EPPrimaryButton(filled: false))
        }
        .padding(28).background(EPStyle.paper)
        .onAppear { withAnimation(reduceMotion ? nil : .easeOut(duration: 0.6)) { appeared = true } }
        .modifier(EPHTMLExporter(card: card, store: store, preparing: $preparingHTML))
        .task(id: card.id) {
            guard card.kind == .memory else { return }
            do {
                archive = EPSharedCard(data: try EPArchiveDocument(card: card, store: store).data)
                let png = try EPCardImageDocument(card: card, imageURL: store.fileURL(card.imageFile), back: false)
                #if os(iOS)
                if let image = UIImage(data: png.data) { cover = Image(uiImage: image) }
                #else
                if let image = NSImage(data: png.data) { cover = Image(nsImage: image) }
                #endif
            } catch { exportError = error.localizedDescription }
        }
        .interactiveDismissDisabled()
    }
}

enum EPPostcardQR {
    static func image(_ value: String) -> Image? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(value.utf8)
        guard let output = filter.outputImage,
              let cg = CIContext().createCGImage(output, from: output.extent) else { return nil }
        return Image(decorative: cg, scale: 1)
    }
}

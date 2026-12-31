import SwiftUI
import TipKit

private struct EPRedeemTip: Tip {
    var title: Text { Text(verbatim: epText("收到明信片了嗎？", "Got a postcard?")) }
    var message: Text? {
        Text(verbatim: epText("貼上分享訊息或掃描 QR Code。領取後，信件會在收件匣等你開封。", "Paste the shared message or scan its QR code. Your letter will be saved in the inbox."))
    }
    var image: Image? { Image(systemName: "envelope.open") }
}

struct EPGoogleSendButton: View {
    let store: EPStore
    let card: EPCard
    @State private var showing = false

    var body: some View {
        if card.kind == .memory && !card.isDemo && card.isReady && !card.needsMediaDownload {
            Button(epText("用序號寄出", "Send with a code"), systemImage: "paperplane") { showing = true }
                .sheet(isPresented: $showing) {
                    NavigationStack {
                        EPGooglePostView(store: store, card: card, open: { _ in })
                            .toolbar {
                                ToolbarItem(placement: .cancellationAction) {
                                    Button(epText("完成", "Done")) { showing = false }
                                }
                            }
                    }
                }
        }
    }
}

struct EPGooglePostView: View {
    let store: EPStore
    let card: EPCard?
    let open: (EPCard) -> Void
    @State private var post = EPGooglePost.current
    @State private var ticket: EPGooglePost.Ticket?
    @State private var code = ""
    private let redeemTip = EPRedeemTip()
    @State private var scanner = false
    @State private var busy = false
    @State private var preparingHTML = false
    @State private var sentNow = false
    @State private var confirming = false
    @State private var uploadConsent = false
    @State private var groupDelivery = false
    @State private var recipientLimit = 5
    @State private var message = ""

    var body: some View {
        Form {
            if let card {
                if sentNow {
                    EPPostalRitual(card: card)
                        .task {
                            do { try await Task.sleep(for: .seconds(2.4)) } catch { return }
                            sentNow = false
                        }
                }
                sender(card)
                if card.kind == .memory {
                    Section(epText("離線分享", "Offline sharing")) {
                        Button(epText("匯出 HTML 明信片", "Export HTML postcard"), systemImage: "globe") { preparingHTML = true }
                            .disabled(card.needsMediaDownload || preparingHTML)
                            .modifier(EPHTMLExporter(card: card, store: store, preparing: $preparingHTML))
                    }
                }
            } else { receiver }
            if busy { ProgressView() }
            if !message.isEmpty { Text(message) }
        }
        .disabled(busy)
        .navigationTitle(card == nil ? epText("領取明信片", "Redeem postcard") : epText("用序號寄出", "Send with a code"))
        .onAppear {
            post = .current
            ticket = nil
            if let card {
                do { ticket = try post.ticket("send/" + card.id) } catch { message = error.localizedDescription }
            }
        }
        .sheet(isPresented: $scanner) { EPQRScanner { code = $0; message = "" } }
    }

    private var receiver: some View {
        Section(epText("領取序號", "Redemption code")) {
            TipView(redeemTip)
            TextField("EP-XXXX-XXXX-XX", text: $code, axis: .vertical)
                .lineLimit(1...3)
                .autocorrectionDisabled()
                .font(.body.monospaced())
                .onChange(of: code) { _, input in
                    message = ""
                    if let value = EPCode.sharedCode(input, endpoint: post.endpoint), input != value {
                        code = value
                    }
                }
            Button(epText("掃描 QR Code", "Scan QR code"), systemImage: "qrcode.viewfinder") { scanner = true }
            Text(epText("同一台裝置重複領取不會多占名額。", "Claiming again on this device does not use another slot.")).font(.caption)
            Button(epText("領取並收藏", "Receive and save")) {
                run {
                    guard let value = EPCode.sharedCode(code, endpoint: post.endpoint) else {
                        throw EPFailure.message(epText("請輸入完整的十碼序號。", "Enter the full 10-character code."))
                    }
                    let saved = try await post.claim(value, store: store)
                    message = epText("已加入收藏。", "Saved to your collection.")
                    redeemTip.invalidate(reason: .actionPerformed)
                    open(saved)
                }
            }.disabled(post.endpoint.isEmpty || code.isEmpty)
        }
    }

    @ViewBuilder
    private func sender(_ card: EPCard) -> some View {
        Section(card.displayTitle) {
            if let ticket, let code = ticket.code, let expires = ticket.expires, expires > .now, !ticket.revoked, ticket.status != "expired" {
                Text(ticket.statusLabel).font(.headline)
                if ticket.status != "claimed" {
                    if let image = EPPostcardQR.image(code) {
                        image.interpolation(.none).resizable().scaledToFit().frame(width: 190, height: 190)
                            .padding().background(.white).frame(maxWidth: .infinity)
                    }
                    Text(code).font(.title3.monospaced()).textSelection(.enabled)
                    #if os(iOS)
                    EPPrintCard(card:card,store:store,code:code,expires:expires)
                    #endif
                    ShareLink(item: code) {
                        Label(epText("分享序號", "Share code"), systemImage: "number")
                    }
                }
                Text(epText("有效期限 ", "Expires ") + expires.formatted())
                Button(epText("撤回序號", "Revoke code"), role: .destructive) { confirming = true }
                    .confirmationDialog(epText("已下載的副本仍會保留。", "Downloaded copies will remain."), isPresented: $confirming, titleVisibility: .visible) {
                        Button(epText("確認撤回", "Revoke"), role: .destructive) {
                            run {
                                guard try await post.request("revoke", ticket: ticket).revoked == true else { throw EPGooglePost.invalid }
                                self.ticket = try post.updateStatus("revoked", original: ticket, cardID: card.id)
                                message = epText("已撤回。", "Code revoked.")
                            }
                        }
                    }
            } else {
                if let ticket, ticket.code != nil { Text(ticket.statusLabel).font(.headline) }
                Picker(epText("領取方式", "Recipients"), selection: $groupDelivery) {
                    Text(epText("單人", "One person")).tag(false)
                    Text(epText("多人", "Group")).tag(true)
                }.pickerStyle(.segmented)
                if groupDelivery {
                    Stepper(epText("最多 \(recipientLimit) 台裝置", "Up to \(recipientLimit) devices"), value: $recipientLimit, in: 2...50)
                    Text(epText("共用同一組序號或 QR Code。任何拿到序號的人都能領取，直到名額用完。", "Share one code or QR code. Anyone with it can claim until all slots are taken."))
                }
                Text(epText("序號有效 7 天。文字、地名、照片和錄音會上傳到 Google Drive，郵局管理者可讀取。", "Valid for 7 days. Text, place, photos and audio are stored in Google Drive and readable by the post office owner.")).font(.footnote)
                NavigationLink(EPPolicyView.title) { EPPolicyView() }
                Toggle(epText("我有權分享這封信，並同意上傳至 Google 郵局。", "I have permission to share this postcard and agree to upload it to Google Post."), isOn: $uploadConsent)
                    .onChange(of: groupDelivery) { uploadConsent = false }
                    .onChange(of: recipientLimit) { uploadConsent = false }
                Button(epText("上傳並取得序號", "Upload and get code")) {
                    run {
                        let limit = groupDelivery ? recipientLimit : 1
                        if groupDelivery {
                            let service = try await post.request("ping")
                            guard service.service == "EchoPost/4" else {
                                throw EPFailure.message(epText("郵局尚未更新至第 4 版，可先用 HTML 分享給多人。", "Group codes require post office v4. Share HTML in the meantime."))
                            }
                        }
                        if ticket?.expires != nil { try reset(card) }
                        var value = try post.ticket("send/" + card.id)
                        value.recipientLimit = limit
                        var copy = card
                        copy.replyTo = nil
                        copy.favorite = false
                        copy.expiresAt = nil
                        let data = try EPArchiveDocument(card: copy, store: store).data
                        let result = try await post.request(limit > 1 ? "sendGroup" : "send", ticket: value, archive: data)
                        guard (result.recipientLimit ?? 1) == limit else { throw EPGooglePost.invalid }
                        value.receivedCount = result.receivedCount ?? 0
                        guard let raw = result.code, let code = EPCode.scannedCode(raw), let expires = result.expires, expires > .now else { throw EPGooglePost.invalid }
                        value.code = code
                        value.expires = expires
                        value.status = "active"
                        value.checkedAt = .now
                        try post.saveTicket(value, "send/" + card.id)
                        ticket = value
                        uploadConsent = false
                        sentNow = true
                    }
                }.disabled(ticket == nil || !uploadConsent || busy)
            }
        }
    }

    private func reset(_ card: EPCard) throws {
        let fresh = EPGooglePost.Ticket()
        try post.saveTicket(fresh, "send/" + card.id)
        ticket = fresh
    }

    private func run(_ operation: @escaping @MainActor () async throws -> Void) {
        busy = true
        message = ""
        Task {
            defer { busy = false }
            do { try await operation() } catch { message = error.localizedDescription }
        }
    }
}

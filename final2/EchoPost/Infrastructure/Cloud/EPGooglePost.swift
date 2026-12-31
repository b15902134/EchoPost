import Foundation
import CryptoKit

private final class EPGoogleRedirects: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask,
                    willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest,
                    completionHandler: @escaping @Sendable (URLRequest?) -> Void) {
        guard let url = request.url, url.scheme == "https",
              url.host == "script.googleusercontent.com", url.port == nil,
              request.httpMethod == "GET" else {
            completionHandler(nil)
            return
        }
        completionHandler(URLRequest(url: url))
    }
}

struct EPGooglePost: Codable {
    var endpoint = "https://script.google.com/macros/s/AKfycbxbWcarRHSQjW8AVuy9xazwWKn7QgMrb9ZVxt9XLQSwQTp9RBOc5_Xb6m5oKFhAqJOS/exec"
    var key = ""
    private static let service = "EchoPost.GooglePost"

    static var current: Self {
        guard let data = EPKeychain.read(service: service),
              var value = try? JSONDecoder().decode(Self.self, from: data) else { return Self() }
        if !value.key.hasPrefix("device-") { value.key = "" }
        return value
    }

    func save() throws {
        try EPKeychain.write(JSONEncoder().encode(self), service: Self.service)
    }

    struct Ticket: Codable {
        var token = UUID().uuidString
        var code: String?
        var expires: Date?
        var status: String?
        var checkedAt: Date?
        var recipientLimit: Int?
        var receivedCount: Int?

        var revoked: Bool { status == "revoked" }
        var statusLabel: String {
            if revoked { return epText("已撤回", "Revoked") }
            if let expires, expires <= .now { return epText("已過期", "Expired") }
            if let limit = recipientLimit, limit > 1, status != "expired" {
                let count = receivedCount ?? 0
                return epText("已領取 \(count)／\(limit) 台", "\(count) of \(limit) devices claimed")
            }
            switch status {
            case "claimed": return epText("已領取", "Claimed")
            case "active": return epText("等待領取", "Awaiting pickup")
            case "expired": return epText("已過期", "Expired")
            default: return epText("已寄出", "Sent")
            }
        }
    }

    func existingTicket(_ id: String) -> Ticket? {
        guard let data = EPKeychain.read(service: ticketID(id)) else { return nil }
        return try? JSONDecoder().decode(Ticket.self, from: data)
    }

    func updateStatus(_ status: String, original: Ticket, cardID: String, receivedCount: Int? = nil, recipientLimit: Int? = nil) throws -> Ticket? {
        let id = "send/" + cardID
        guard var current = existingTicket(id), current.token == original.token,
              current.code == original.code, !current.revoked else { return nil }
        current.status = status
        if let recipientLimit { current.recipientLimit = recipientLimit }
        if let receivedCount { current.receivedCount = max(current.receivedCount ?? 0, receivedCount) }
        current.checkedAt = .now
        try saveTicket(current, id)
        return current
    }

    func ticketID(_ id: String) -> String { Self.service + "/" + endpoint + "/" + id }

    func ticket(_ id: String) throws -> Ticket {
        let service = ticketID(id)
        if let data = EPKeychain.read(service: service) {
            return try JSONDecoder().decode(Ticket.self, from: data)
        }
        let value = Ticket()
        try saveTicket(value, id)
        return value
    }

    func saveTicket(_ value: Ticket, _ id: String) throws {
        try EPKeychain.write(JSONEncoder().encode(value), service: ticketID(id))
    }

    struct Response: Decodable {
        var status: String?
        var service: String?
        var canSend: Bool?
        var recipientLimit: Int?
        var receivedCount: Int?
        var code: String?
        var expires: Date?
        var archive: EPArchive?
        var revoked: Bool?
        var error: String?
    }

    static var invalid: EPFailure {
        .message(epText("郵局回傳的資料不完整，請確認部署網址與權限。", "Invalid response. Check the deployment URL and access."))
    }

    func request(_ action: String, ticket: Ticket? = nil, archive: Data? = nil) async throws -> Response {
        guard endpoint.range(of: #"^https://script\.google\.com/macros/s/[A-Za-z0-9_-]+/exec$"#, options: .regularExpression) != nil,
              let url = URL(string: endpoint) else {
            throw EPFailure.message(epText("郵局連線設定無效，請聯絡管理者。", "Invalid post office connection. Contact the owner."))
        }
        var body: [String: Any] = ["action": action]
        if action == "sendGroup" { body["recipientLimit"] = ticket?.recipientLimit }
        if action != "claim" && action != "ping" {
            if key.isEmpty {
                let device = try self.ticket("device")
                body["key"] = "device-" + device.token
            } else {
                body["key"] = key
            }
        }
        body["token"] = ticket?.token
        body["code"] = ticket?.code
        if let archive { body["archive"] = try JSONSerialization.jsonObject(with: archive) }
        var request = URLRequest(url: url, timeoutInterval: 60)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body, options: .withoutEscapingSlashes)
        let tooLarge = EPFailure.message(epText("明信片超過 12 MB，請減少照片。", "Over 12 MB. Remove some photos."))
        guard (request.httpBody?.count ?? 0) <= 12_000_000 else { throw tooLarge }
        let configuration = URLSessionConfiguration.ephemeral
        configuration.urlCache = nil
        configuration.httpShouldSetCookies = false
        let session = URLSession(configuration: configuration, delegate: EPGoogleRedirects(), delegateQueue: nil)
        defer { session.finishTasksAndInvalidate() }
        let (data, response) = try await session.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200, data.count <= 12_004_096,
              let result = try? EPJSON.decoder().decode(Response.self, from: data) else { throw Self.invalid }
        switch result.error {
        case nil: return result
        case "size": throw tooLarge
        case "mode": throw EPFailure.message(epText("這次寄件已有序號，請使用原本的領取上限重試。", "Retry with the original recipient limit."))
        case "unavailable": throw EPFailure.message(epText("序號不存在、已過期、已撤回或領取名額已滿。", "Unknown, expired, revoked or fully claimed."))
        case "key": throw EPFailure.message(epText("郵局尚未開放免申請寄件。可先分享 HTML 明信片。", "Direct sending is not available yet. You can share an HTML postcard."))
        case "quota": throw EPFailure.message(epText("今日寄件已達上限，請於台北時間午夜後再試，或改用 HTML 分享。", "Daily sending limit reached. Try again after midnight in Taipei or share HTML."))
        case "slow": throw EPFailure.message(epText("寄件太快了，請稍候 30 秒再試。", "Please wait 30 seconds before sending another postcard."))
        case "busy", "server": throw EPFailure.message(epText("郵局暫時無法處理，請稍後重試。", "Post office unavailable. Try again shortly."))
        default: throw Self.invalid
        }
    }

    @MainActor
    func claim(_ code: String, store: EPStore) async throws -> EPCard {
        var token = try ticket("receive/" + code)
        token.code = code
        let receipt = "google-" + Data(SHA256.hash(data: Data(token.token.utf8))).base64EncodedString()
        if let saved = store.cards.first(where: { $0.receiptId == receipt }) { return saved }
        guard let archive = try await request("claim", ticket: token).archive,
              archive.format == "EchoPost", archive.version == 1,
              let audio = Data(base64Encoded: archive.audio), audio.count <= 2_000_000,
              (archive.card.albumPhotos?.count ?? 0) <= 11 else { throw Self.invalid }
        var card = archive.card
        card.id = UUID().uuidString
        card.kind = .memory
        card.receiptId = receipt
        card.accountId = nil
        card.shareId = nil
        card.shareCode = nil
        card.versionId = nil
        card.replyTo = nil
        card.unlockAt = nil
        card.expiresAt = nil
        card.openedAt = nil
        card.deliveryStatus = ""
        card.privateCity = nil
        card.latitude = nil
        card.longitude = nil
        card.isDemo = false
        card.favorite = false
        card.audioFile = nil
        card.imageFile = nil
        card.duration = 0
        let originalSamples = card.validatedArtworkSamples
        card.widgetAllowed = nil
        card.waveform = []
        guard card.isReady else { throw Self.invalid }
        var files: [URL] = []
        defer { for file in files { try? FileManager.default.removeItem(at: file) } }
        card.albumPhotos = try card.albumPhotos?.map {
            guard $0.count <= 2_000_000 else { throw Self.invalid }
            return try EPImages.jpeg($0)
        }
        if let encoded = archive.image {
            guard let data = Data(base64Encoded: encoded), data.count <= 2_000_000 else { throw Self.invalid }
            let file = store.newMediaURL(extension: "jpg")
            files.append(file)
            try EPImages.jpeg(data).write(to: file, options: .atomic)
            card.imageFile = file.lastPathComponent
        }
        if !audio.isEmpty {
            let source = store.newMediaURL(extension: audio.starts(with: "RIFF".utf8) ? "wav" : "m4a")
            defer { try? FileManager.default.removeItem(at: source) }
            try audio.write(to: source, options: .atomic)
            let file = store.newMediaURL(extension: "m4a")
            files.append(file)
            card.duration = try await EPAudio().importAudio(from: source, to: file)
            if let originalSamples { card.waveform = originalSamples }
            else { card.waveform = try await EPAudioAnalysis.waveform(from: file) }
            card.audioFile = file.lastPathComponent
        }
        guard card.isReady else { throw Self.invalid }
        if let saved = store.cards.first(where: { $0.receiptId == receipt }) { return saved }
        try store.save(card)
        files.removeAll()
        return card
    }
}

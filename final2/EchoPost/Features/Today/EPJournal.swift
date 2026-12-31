import SwiftUI

struct EPJournal: View {
    let cards: [EPCard]
    let store: EPStore
    let open: (EPCard) -> Void
    @State private var index = 0
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.accessibilityReduceMotion) private var reduced
    var body: some View {
        if !cards.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(epText("收藏選頁", "From the collection")).font(.headline)
                    Spacer()
                    Text("\(min(index + 1, cards.count)) / \(cards.count)").font(.caption.monospacedDigit())
                }
                ScrollView(.horizontal) {
                    LazyHStack(spacing: 16) {
                        ForEach(Array(cards.enumerated()), id: \.element.id) { offset, card in
                            Button { open(card) } label: {
                                VStack(alignment: .leading, spacing: 10) {
                                    EPPostcardFront(card: card, imageURL: store.fileURL(card.imageFile), compact: true)
                                        .frame(height: 218).clipped().accessibilityHidden(true)
                                    Text(card.displayTitle).font(.system(.title3, design: .serif).bold()).lineLimit(textSize.isAccessibilitySize ? nil : 2)
                                    let layout = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
                                    layout {
                                        if !card.place.isEmpty { Label(card.place, systemImage: "mappin") }
                                        if !textSize.isAccessibilitySize { Spacer() }
                                        Text(card.createdAt, style: .date)
                                    }.font(.caption).foregroundStyle(.secondary)
                                }.padding(14).background(EPStyle.card, in: RoundedRectangle(cornerRadius: 18))
                            }.buttonStyle(.plain).accessibilityElement(children: .combine).containerRelativeFrame(.horizontal)
                                .id(offset)
                                .scrollTransition { content, phase in
                                    content.scaleEffect(reduced || phase.isIdentity ? 1 : 0.94)
                                }
                        }
                    }.scrollTargetLayout()
                }.scrollTargetBehavior(.viewAligned).scrollIndicators(.hidden)
                    .scrollPosition(id: Binding<Int?>(get: { index }, set: { if let value = $0 { index = value } }))
            }
        }
    }
}

struct EPYearReview: View {
    let store: EPStore
    let audio: EPAudio
    @State private var selectedMemory: EPCard?
    @State private var year = Calendar(identifier: .gregorian).component(.year, from: .now)
    private var calendar: Calendar {
        var value = Calendar(identifier: .gregorian)
        value.locale = Locale(identifier: "en_US")
        return value
    }
    var body: some View {
        let archive = store.cards.filter { !$0.isDemo && !$0.isLocked && [.memory,.capsule].contains($0.kind) }
        let years = Set(archive.map { calendar.component(.year, from: $0.createdAt) } + [year]).sorted(by: >)
        let cards = archive.filter { calendar.component(.year, from: $0.createdAt) == year }
        let places = Dictionary(grouping: cards.filter { !$0.place.isEmpty }, by: \.place)
        List {
            Picker(epText("年度", "Year"), selection: $year) {
                ForEach(years, id: \.self) { Text(String($0)).tag($0) }
            }
            Section {
                LabeledContent(epText("明信片", "Postcards"), value: String(cards.count))
                LabeledContent(epText("照片", "Photos"), value: String(cards.reduce(0) { $0 + ($1.imageFile == nil ? 0 : 1) + ($1.albumPhotos?.count ?? 0) }))
                LabeledContent(epText("聲音總長", "Audio duration"), value: Duration.seconds(cards.reduce(0.0) { $0 + $1.duration }).formatted(.time(pattern: .hourMinuteSecond)))
                LabeledContent(epText("地點", "Places"), value: String(places.count))
            }
            Section(epText("常去的地方", "Most visited places")) {
                ForEach(places.keys.sorted { (places[$0]?.count ?? 0) > (places[$1]?.count ?? 0) }.prefix(10), id: \.self) { name in
                    LabeledContent(name, value: EPInterfaceLanguage.postcardCount(places[name]?.count ?? 0))
                }
            }
            if cards.isEmpty {
                ContentUnavailableView(epText("這一年還沒有回憶", "No memories this year"), systemImage: "calendar")
            }
            let months = Dictionary(grouping: cards) { calendar.component(.month, from: $0.createdAt) }
            ForEach(months.keys.sorted(), id: \.self) { month in
                Section(epText("\(month) 月", calendar.monthSymbols[month - 1])) {
                    ForEach((months[month] ?? []).sorted { $0.createdAt < $1.createdAt }) { item in
                        Button { selectedMemory = item } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                EPCompactRow(card: item, store: store)
                                if !item.message.isEmpty { Text(item.message).lineLimit(2).font(.callout).foregroundStyle(.secondary) }
                            }
                        }
                    }
                }
            }
        }.navigationTitle(epText("聲音年鑑", "Sound yearbook"))
            .sheet(item: $selectedMemory) { item in
                EPDetailView(initial: item, store: store, audio: audio, onClose: { selectedMemory = nil })
            }
    }
}

struct EPMailbox: View {
    let store: EPStore
    let open: (EPCard) -> Void
    @State private var sent = false
    @State private var tickets: [String: EPGooglePost.Ticket] = [:]
    @State private var refreshing = false
    @State private var refreshID = UUID()
    @State private var query = ""
    @State private var message = ""
    @State private var selected: EPCard?
    var body: some View {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let visible = store.cards.filter { card in
            let inFolder = sent ? tickets[card.id]?.code != nil : card.receiptId?.hasPrefix("google-") == true
            return inFolder && (term.isEmpty || [card.title, card.sender, card.recipient].contains { $0.localizedCaseInsensitiveContains(term) })
        }
        List {
            Picker(epText("信箱", "Mailbox"), selection: $sent) {
                Text(epText("收件匣", "Inbox")).tag(false)
                Text(epText("寄件匣", "Sent")).tag(true)
            }.pickerStyle(.segmented)
            if sent && refreshing { ProgressView(epText("更新寄件狀態…", "Refreshing delivery status…")) }
            if sent && !message.isEmpty { Text(message).font(.footnote) }
            if visible.isEmpty && !term.isEmpty {
                ContentUnavailableView.search(text: term)
            } else if visible.isEmpty && !refreshing {
                ContentUnavailableView(epText("尚無信件", "No letters yet"), systemImage: "tray")
            }
            ForEach(visible) { card in
                Button {
                    if sent { selected = card } else { open(card) }
                } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(card.displayTitle).font(.headline)
                        if sent, let ticket = tickets[card.id] {
                            Text(ticket.statusLabel)
                            if let checked = ticket.checkedAt {
                                Text(epText("更新於 ", "Updated ") + checked.formatted(date: .abbreviated, time: .shortened))
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                        } else {
                            Label(card.openedAt == nil ? epText("未讀", "Unread") : epText("已讀", "Read"), systemImage: card.openedAt == nil ? "envelope.fill" : "envelope.open")
                        }
                    }
                }
            }
        }.navigationTitle(epText("信箱", "Mailbox"))
            .searchable(text: $query, prompt: epText("搜尋標題、寄件人或收件人", "Search title, sender or recipient"))
            .task(id: sent) {
                if sent { await refresh() }
                else { refreshID = UUID(); refreshing = false }
            }
            .refreshable { if sent && !refreshing { await refresh(force: true) } }
            .sheet(item: $selected, onDismiss: { Task { await refresh() } }) { card in
                NavigationStack {
                    EPGooglePostView(store: store, card: card, open: open)
                        .toolbar { Button(epText("完成", "Done")) { selected = nil } }
                }
            }
    }

    private func refresh(force: Bool = false) async {
        guard sent else { return }
        let id = UUID()
        refreshID = id
        refreshing = true
        defer { if refreshID == id { refreshing = false } }
        let post = EPGooglePost.current
        var snapshot: [String: EPGooglePost.Ticket] = [:]
        for card in store.cards where card.kind == .memory && !card.isDemo {
            if let ticket = post.existingTicket("send/" + card.id), ticket.code != nil {
                snapshot[card.id] = ticket
            }
        }
        tickets = snapshot
        message = ""
        for (cardID, ticket) in snapshot where (ticket.expires ?? .distantPast) > .now {
            guard !Task.isCancelled, refreshID == id else { return }
            if ticket.revoked || ticket.status == "expired" { continue }
            if !force, let checked = ticket.checkedAt, Date.now.timeIntervalSince(checked) < 30 { continue }
            do {
                let result = try await post.request("status", ticket: ticket)
                guard refreshID == id, !Task.isCancelled else { return }
                guard let status = result.status, ["active", "claimed", "revoked", "expired"].contains(status) else {
                    throw EPGooglePost.invalid
                }
                if let updated = try post.updateStatus(status, original: ticket, cardID: cardID, receivedCount: result.receivedCount, recipientLimit: result.recipientLimit) {
                    tickets[cardID] = updated
                }
            } catch {
                guard refreshID == id, !Task.isCancelled else { return }
                message = epText("無法更新領取狀態，請檢查連線及郵局部署版本。", "Could not refresh pickup status. Check the connection and deployment.")
                break
            }
        }
    }
}

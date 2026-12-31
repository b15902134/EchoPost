import SwiftUI

struct EPMemoryBrowser: View {
    @Environment(\.locale) private var interfaceLocale
    let cards: [EPCard]
    let store: EPStore
    let style: String
    let open: (EPCard) -> Void
    @Environment(\.dynamicTypeSize) private var typeSize
    private var monthlyGroups: [(month: Date, items: [EPCard])] {
        let calendar = Calendar.current
        var groups: [(month: Date, items: [EPCard])] = []
        // Cards arrive in the chosen order. Group once, preserving that order.
        for card in cards {
            let month = calendar.dateInterval(of: .month, for: card.createdAt)?.start ?? card.createdAt
            if groups.last?.month == month {
                groups[groups.count - 1].items.append(card)
            } else {
                groups.append((month, [card]))
            }
        }
        return groups
    }

    var body: some View {
        if style == "手帳" {
            LazyVStack(alignment: .leading, spacing: 25) {
                ForEach(cards) { card in
                    HStack(alignment: .top, spacing: 16) {
                        VStack(spacing: 5) {
                            Text(card.createdAt, format: .dateTime.day()).font(.system(.title2, design: .serif))
                            Text(card.createdAt, format: .dateTime.month(.abbreviated)).font(.caption)
                        }.foregroundStyle(EPStyle.green).frame(width: 45)
                        Button { open(card) } label: {
                            VStack(alignment: .leading, spacing: 10) {
                                EPBrowserCard(card: card, store: store)
                                if !card.isLocked { Text(card.message).font(.system(.caption, design: .serif)).lineLimit(3).foregroundStyle(EPStyle.muted) }
                            }
                        }.buttonStyle(.plain)
                        .modifier(EPCollectionActions(card: card, store: store, open: open))
                    }
                }
            }
        } else if style == "藝廊" {
            LazyVStack(alignment: .leading, spacing: EPInterface.Space.section) {
                ForEach(monthlyGroups, id: \.month) { group in
                    let month = group.month
                    let items = group.items
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text(month, format: .dateTime.year().month(.wide).locale(interfaceLocale))
                                .epInterfaceFont(EPInterface.sectionTitle, size: 20, style: .title3).accessibilityAddTraits(.isHeader)
                            Spacer()
                            Text(verbatim: EPInterfaceLanguage.postcardCount(items.count)).font(EPInterface.caption).foregroundStyle(EPStyle.muted)
                        }
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: typeSize.isAccessibilitySize ? 260 : 140), spacing: 16)], alignment: .leading, spacing: 24) {
                            ForEach(items) { card in
                                Button { open(card) } label: {
                                    VStack(alignment: .leading, spacing: 6) {
                                        if card.isLocked {
                                            Label(String(localized: "封存中", bundle: EPInterfaceLanguage.bundle), systemImage: "lock").frame(maxWidth: .infinity, minHeight: 185)
                                        } else {
                                            EPTemplateThumbnail(card: card, imageURL: store.fileURL(card.imageFile))
                                        }
                                        Text(card.displayTitle).font(.headline).lineLimit(2)
                                        Text(card.createdAt, format: .dateTime.month().day())
                                            .font(.caption).foregroundStyle(EPStyle.muted)
                                        if card.kind == .draft { Text(String(localized: "草稿 · 長按管理", bundle: EPInterfaceLanguage.bundle)).font(.caption) }
                                    }
                                }.buttonStyle(.plain)
                                .modifier(EPCollectionActions(card: card, store: store, open: open))
                            }
                        }
                    }
                }
            }
        } else if style == "檔案館" {
            LazyVStack(alignment: .leading, spacing: 20) {
                ForEach(monthlyGroups, id: \.month) { group in
                    EPArchiveMonth(title: group.month.formatted(.dateTime.year().month(.wide).locale(interfaceLocale)),
                                   cards: group.items, store: store, open: open)
                }
            }
        } else {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: style == "收藏桌" ? 240 : 260), spacing: style == "收藏桌" ? 27 : 20)], spacing: 25) {
                ForEach(cards) { card in
                    Button { open(card) } label: {
                        EPBrowserCard(card: card, store: store)
                            .rotationEffect(.degrees(style == "收藏桌" ? tilt(card.id) : 0))
                            .padding(style == "收藏桌" ? 7 : 0)
                    }.buttonStyle(.plain)
                    .modifier(EPCollectionActions(card: card, store: store, open: open))
                }
            }
        }
    }

    private func tilt(_ id: String) -> Double {
        Double(id.utf8.reduce(0, { ($0 + Int($1)) % 7 })) - 3
    }
}

private struct EPBrowserCard: View {
    let card: EPCard
    let store: EPStore
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if card.isLocked {
                EPEnvelope(sender: String(localized: "未來的自己", bundle: EPInterfaceLanguage.bundle), style: card.cardDesign.studioOptions.envelope, postmark: card.cardDesign.studioOptions.postmark)
                Text(card.displayTitle).font(.headline).padding(.top, 10)
            } else {
                EPPostcardFront(card: card, imageURL: store.fileURL(card.imageFile), compact: true)
            }
            if card.kind == .draft { Text(String(localized: "草稿 · 點一下繼續製作，長按可刪除", bundle: EPInterfaceLanguage.bundle)).font(.caption).foregroundStyle(EPStyle.muted) }
        }
    }
}

private struct EPArchiveMonth: View {
    let title: String
    let cards: [EPCard]
    let store: EPStore
    let open: (EPCard) -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack { Text(title).font(.system(.headline, design: .monospaced)); Spacer(); Text(String(localized: "\(cards.count) 封", bundle: EPInterfaceLanguage.bundle)).font(.caption) }
                .foregroundStyle(EPStyle.green)
            if cards.contains(where: { $0.kind == .draft }) {
                Text(String(localized: "點一下草稿繼續製作，長按可刪除", bundle: EPInterfaceLanguage.bundle)).font(.caption).foregroundStyle(EPStyle.muted)
            }
            Rectangle().fill(EPStyle.line).frame(height: 1)
            ForEach(cards) { card in
                Button { open(card) } label: { EPCompactRow(card: card, store: store) }.buttonStyle(.plain)
                    .modifier(EPCollectionActions(card: card, store: store, open: open))
            }
        }.padding(.vertical, 6)
    }
}


private struct EPCollectionActions: ViewModifier {
    let card: EPCard
    let store: EPStore
    let open: (EPCard) -> Void
    @State private var confirmingDelete = false
    @State private var errorMessage = ""
    @State private var showingError = false

    func body(content: Content) -> some View {
        content
            .contextMenu {
                if card.kind == .draft {
                    Button(String(localized: "繼續製作", bundle: EPInterfaceLanguage.bundle), systemImage: "pencil") { open(card) }
                }
                Button(String(localized: "刪除本機收藏", bundle: EPInterfaceLanguage.bundle), systemImage: "trash", role: .destructive) {
                    confirmingDelete = true
                }
            }
            .alert(String(localized: "刪除本機收藏「\(card.displayTitle)」？", bundle: EPInterfaceLanguage.bundle), isPresented: $confirmingDelete) {
                Button(String(localized: "取消", bundle: EPInterfaceLanguage.bundle), role: .cancel) {}
                Button(String(localized: "刪除", bundle: EPInterfaceLanguage.bundle), role: .destructive) {
                    do {
                        try store.remove(card)
                    } catch {
                        errorMessage = error.localizedDescription
                        showingError = true
                    }
                }
            } message: {
                Text(String(localized: "刪除後無法復原。", bundle: EPInterfaceLanguage.bundle))
            }
            .alert(String(localized: "無法刪除收藏", bundle: EPInterfaceLanguage.bundle), isPresented: $showingError) {
                Button(String(localized: "好", bundle: EPInterfaceLanguage.bundle), role: .cancel) {}
            } message: {
                Text(errorMessage)
            }
    }
}

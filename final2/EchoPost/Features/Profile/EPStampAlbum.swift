import SwiftUI

struct EPStampAlbum: View {
    let store: EPStore
    @State private var selected: EPStampMotif?
    private var realCards: [EPCard] { store.cards.filter { !$0.isDemo && $0.kind != .draft } }
    private var used: Set<EPStampMotif> { Set(realCards.map { $0.cardDesign.stamp }) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                EPSectionTitle(title: String(localized: "郵票也是一種回憶", bundle: EPInterfaceLanguage.bundle), subtitle: String(localized: "60 款可自由使用的郵票，記下你曾寄出的心意。", bundle: EPInterfaceLanguage.bundle))
                HStack {
                    EPAlbumBadge(title: String(localized: "第一封回憶", bundle: EPInterfaceLanguage.bundle), symbol: "envelope", unlocked: !realCards.isEmpty)
                    EPAlbumBadge(title: String(localized: "十張時光", bundle: EPInterfaceLanguage.bundle), symbol: "rectangle.stack", unlocked: realCards.filter { $0.kind == .memory || $0.kind == .capsule }.count >= 10)
                    EPAlbumBadge(title: String(localized: "遠方的回信", bundle: EPInterfaceLanguage.bundle), symbol: "arrowshape.turn.up.left", unlocked: realCards.contains { $0.kind == .received && $0.replyTo != nil })
                }
                Text(String(localized: "已使用 \(used.count) / 60 款", bundle: EPInterfaceLanguage.bundle)).font(.caption.monospaced()).foregroundStyle(EPStyle.muted)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 80))], spacing: 19) {
                    ForEach(EPStampMotif.allCases) { motif in
                        Button { selected = motif } label: {
                            VStack(spacing: 9) {
                                EPStamp(motif: motif).padding(7)
                                Text(motif.title).font(.caption2).foregroundStyle(EPStyle.green)
                                Image(systemName: used.contains(motif) ? "checkmark.seal.fill" : "seal")
                                    .font(.caption).foregroundStyle(used.contains(motif) ? EPStyle.green : EPStyle.tan)
                            }
                        }.buttonStyle(.plain)
                    }
                }
                Text(String(localized: "紀念章依這部裝置的非示範收藏計算。所有郵票都能使用，沒有付費解鎖。", bundle: EPInterfaceLanguage.bundle))
                    .font(.caption).foregroundStyle(EPStyle.muted)
            }.padding(24).frame(maxWidth: 850).frame(maxWidth: .infinity)
        }
        .background { EPPaperBackground() }.navigationTitle(String(localized: "郵票圖鑑", bundle: EPInterfaceLanguage.bundle))
        .sheet(item: $selected) { motif in
            VStack(spacing: 25) {
                EPStamp(motif: motif).scaleEffect(2).padding(60)
                Text(motif.title).font(.system(.title2, design: .serif))
                Text(used.contains(motif) ? String(localized: "這枚郵票已出現在你的回憶裡。", bundle: EPInterfaceLanguage.bundle) : String(localized: "在明信片設計室的裝飾頁就能使用。", bundle: EPInterfaceLanguage.bundle))
                    .font(.callout).foregroundStyle(EPStyle.muted)
                Button(String(localized: "完成", bundle: EPInterfaceLanguage.bundle)) { selected = nil }.buttonStyle(.bordered)
            }.padding(30).presentationDetents([.medium])
        }
    }
}

private struct EPAlbumBadge: View {
    let title: String
    let symbol: String
    let unlocked: Bool
    var body: some View {
        VStack(spacing: 9) {
            Image(systemName: symbol).font(.title2).padding(15)
                .background(unlocked ? EPStyle.green.opacity(0.12) : EPStyle.line.opacity(0.3), in: Circle())
            Text(title).font(.caption)
            Text(unlocked ? String(localized: "已解鎖", bundle: EPInterfaceLanguage.bundle) : String(localized: "尚未達成", bundle: EPInterfaceLanguage.bundle)).font(.caption2).foregroundStyle(EPStyle.muted)
        }
        .frame(maxWidth: .infinity)
        .foregroundStyle(unlocked ? EPStyle.green : EPStyle.muted)
        .accessibilityElement(children: .combine)
    }
}

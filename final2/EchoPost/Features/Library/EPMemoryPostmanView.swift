import SwiftUI

struct EPMemoryPostmanView: View {
    let card: EPCard
    let open: () -> Void
    var body: some View {
        Button(action: open) {
            VStack(alignment: .leading, spacing: 12) {
                Label(String(localized: "來自過去的一封信", bundle: EPInterfaceLanguage.bundle), systemImage: "envelope.open").font(.caption).foregroundStyle(EPStyle.muted)
                Text(card.displayTitle).font(.system(.title3, design: .serif)).foregroundStyle(EPStyle.ink)
                    .fixedSize(horizontal: false, vertical: true)
                HStack {
                    Text(card.createdAt, format: .dateTime.year().month().day())
                    Spacer()
                    Text(String(localized: "再聽一次", bundle: EPInterfaceLanguage.bundle)).fontWeight(.medium)
                    Image(systemName: "arrow.up.right").accessibilityHidden(true)
                }.font(.caption).foregroundStyle(EPStyle.green)
            }.padding(.vertical, 18).padding(.horizontal, 20)
                .background(EPStyle.card, in: RoundedRectangle(cornerRadius: 8))
                .overlay(alignment: .leading) { Rectangle().fill(EPStyle.tan).frame(width: 3) }
        }.buttonStyle(.plain).accessibilityElement(children: .combine)
    }
}

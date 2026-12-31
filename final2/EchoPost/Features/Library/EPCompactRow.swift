import SwiftUI
import MapKit

struct EPCompactRow: View {
    let card: EPCard
    let store: EPStore
    var selected: Bool? = nil
    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                EPPhoto(url: card.isLocked ? nil : store.fileURL(card.imageFile), template: card.template)
                if card.isLocked { Image(systemName: "lock.fill").foregroundStyle(.white) }
            }.frame(width: 72, height: 78).clipShape(RoundedRectangle(cornerRadius: 6))
            VStack(alignment: .leading, spacing: 7) {
                Text(card.displayTitle).font(.system(.headline, design: .serif)).fixedSize(horizontal: false, vertical: true)
                Text(card.kind == .sent ? EPDeliveryStatus.text(card) : card.isLocked ? epText("等待開封", "Sealed") : card.kind == .received ? "From. \(card.sender)" : card.place.isEmpty ? EPInterfaceLabel.title(card.category) : card.place)
                    .font(.caption).foregroundStyle(EPStyle.muted)
                HStack(spacing: 7) {
                    if card.isDemo { Text(String(localized: "示範", bundle: EPInterfaceLanguage.bundle)) }
                    if card.hasSound { Text(EPTime.string(card.duration)).monospacedDigit() }
                    if card.favorite { Image(systemName: "heart.fill") }
                }.font(.caption2).foregroundStyle(EPStyle.green)
            }
            Spacer(minLength: 0)
            if let selected {
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.title2).foregroundStyle(selected ? EPStyle.green : EPStyle.muted)
                    .accessibilityHidden(true)
            } else {
                Image(systemName: card.kind == .received && card.openedAt == nil ? "envelope.badge" : "chevron.right").font(.caption).foregroundStyle(EPStyle.muted)
            }
        }
        .padding(12).background(EPStyle.card, in: RoundedRectangle(cornerRadius: 17))
        .overlay(RoundedRectangle(cornerRadius: 17).strokeBorder(EPStyle.line.opacity(0.5)))
        .accessibilityElement(children: .combine)
    }
}

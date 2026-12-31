import SwiftUI

/// Editorial layouts for the eight flagship designs. Long titles remain readable in full-size cards.
struct EPFlagshipFooter: View {
    let card: EPCard
    let compact: Bool
    private var ink: Color { card.cardDesign.palette.accent }
    private var space: CGFloat { compact ? 16 : 24 }

    var body: some View {
        Group {
            switch card.template {
            case .swiss:
                HStack(alignment: .top, spacing: 18) {
                    Text("EP\n01").font(.system(.caption, design: .monospaced, weight: .bold))
                        .fixedSize(horizontal: true, vertical: true)
                        .padding(.top, 4)
                    EPCardCaption(card: card, compact: compact)
                }.padding(space)
            case .paris:
                VStack(alignment: .leading, spacing: 14) {
                    Text(card.recipient.isEmpty ? "Pour les jours à venir" : "To. " + card.recipient)
                        .font(.system(.caption, design: .serif)).italic()
                    EPCardCaption(card: card, compact: compact, showsNames: false)
                    Rectangle().fill(ink.opacity(0.22)).frame(width: 55, height: 1)
                    Text(card.sender.isEmpty ? "De tout cœur" : "From. " + card.sender)
                        .font(.system(.caption, design: .serif)).frame(maxWidth: .infinity, alignment: .trailing)
                }.padding(space)
            case .soundprint:
                VStack(spacing: 15) {
                    EPCardCaption(card: card, compact: compact, centered: true, showsDescription: false)
                    if !card.soundDescription.isEmpty {
                        Text(card.soundDescription).font(.caption).multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }.padding(space)
            case .vinyl:
                HStack(alignment: .top, spacing: 15) {
                    Text("A\n33⅓").font(.system(.caption, design: .monospaced)).foregroundStyle(ink.opacity(0.8))
                        .fixedSize(horizontal: true, vertical: true)
                    VStack(alignment: .leading, spacing: 12) {
                        Text("ORIGINAL FIELD RECORDING").font(.system(.caption2, design: .monospaced))
                        EPCardCaption(card: card, compact: compact)
                    }
                }.padding(space)
            case .cinema:
                VStack(alignment: .leading, spacing: 12) {
                    Text("A MOMENT BY " + (card.sender.isEmpty ? "YOU" : card.sender))
                        .font(.system(.caption2, design: .monospaced)).tracking(1)
                    EPCardCaption(card: card, compact: compact, light: true)
                }.padding(space).foregroundStyle(.white).background(Color(white: 0.08))
            case .seasons:
                VStack(alignment: .leading, spacing: 14) {
                    HStack { Text(String(localized: "季節的聲音", bundle: EPInterfaceLanguage.bundle)).font(.system(.caption, design: .serif)); Spacer(); Text(String(localized: "四季 / ECHOPOST", bundle: EPInterfaceLanguage.bundle)).font(.caption2.monospaced()) }
                    Rectangle().fill(ink.opacity(0.2)).frame(height: 1)
                    EPCardCaption(card: card, compact: compact)
                }.padding(space)
            case .riso:
                VStack(alignment: .leading, spacing: 14) {
                    Text("PRINT No. 027").font(.system(.caption2, design: .monospaced)).tracking(2)
                    EPCardCaption(card: card, compact: compact)
                }.padding(space).overlay(alignment: .leading) { Rectangle().fill(ink).frame(width: 4) }
            case .explorer:
                VStack(alignment: .leading, spacing: 13) {
                    HStack {
                        Text("FIELD NOTE").font(.caption2.monospaced()).tracking(2)
                        Spacer()
                    }
                    EPCardCaption(card: card, compact: compact)
                }.padding(space)
            default:
                EPCardCaption(card: card, compact: compact).padding(space)
            }
        }.foregroundStyle(ink)
    }
}

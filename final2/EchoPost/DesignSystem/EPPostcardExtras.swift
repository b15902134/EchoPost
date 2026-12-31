import SwiftUI

struct EPPhotoStamp: View {
    let url: URL?
    let template: EPTemplate
    let compact: Bool

    var body: some View {
        let width: CGFloat = compact ? 46 : 69
        VStack(spacing: 3) {
            EPPhoto(url: url, template: template).frame(width: width, height: width * 0.9).clipped()
            Text(verbatim: "ECHO  •  POST").font(.system(size: compact ? 6 : 9, weight: .bold, design: .serif))
                .foregroundStyle(Color(epHex: "254239"))
        }
        .padding(5).background(Color(epHex: "fff9e8"))
        .overlay(Rectangle().strokeBorder(.brown.opacity(0.5), style: StrokeStyle(lineWidth: 2, dash: [2, 3])))
        .rotationEffect(.degrees(8)).shadow(color: .black.opacity(0.22), radius: 3, y: 2)
        .accessibilityElement(children: .ignore).accessibilityLabel(epText("照片郵票", "Photo stamp"))
    }
}

struct EPPhotoFinishing: View {
    @Binding var card: EPCard
    let url: URL?
    var body: some View {
        VStack(alignment: .leading) {
            Toggle(epText("用封面照片製作郵票", "Make a stamp from the cover"), isOn: Binding(
                get: { card.usePhotoStamp == true }, set: { card.usePhotoStamp = $0 }))
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 12) {
                    ForEach(EPPhotoFilter.allCases) { filter in
                        let chosen = card.cardDesign.filter == filter
                        Button {
                            var design = card.cardDesign
                            design.filter = filter
                            card.design = design
                        } label: {
                            VStack {
                                EPPhoto(url: url, template: card.template)
                                    .frame(width: 76, height: 60).clipped()
                                    .saturation(filter.saturation).contrast(filter.contrast)
                                    .brightness(filter.brightness).overlay(filter.tint)
                                    .clipShape(RoundedRectangle(cornerRadius: 9))
                                    .overlay { RoundedRectangle(cornerRadius: 9).strokeBorder(chosen ? EPStyle.green : .clear, lineWidth: 3) }
                                Text(filter.title).font(.caption)
                            }
                        }.buttonStyle(.plain).accessibilityLabel(filter.title)
                            .accessibilityAddTraits(chosen ? .isSelected : [])
                    }
                }
            }
        }
    }
}

private struct EPFlap: Shape {
    func path(in rect: CGRect) -> Path {
        Path { p in
            p.move(to: .zero)
            p.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
            p.addLine(to: CGPoint(x: rect.maxX, y: 0))
            p.closeSubpath()
        }
    }
}

struct EPWaxLetter: View {
    let card: EPCard
    let url: URL?
    let opening: Bool
    @Environment(\.accessibilityReduceMotion) private var reduced
    var body: some View {
        ZStack(alignment: .top) {
            RoundedRectangle(cornerRadius: 10).fill(Color(epHex: "B18D60"))
            if opening {
                EPPostcardFront(card: card, imageURL: url, compact: true)
                    .frame(height: 185).clipped().padding(.horizontal, 16)
                    .transition(reduced ? .opacity : .offset(y: 150).combined(with: .opacity))
                    .offset(y: -70)
            }
            RoundedRectangle(cornerRadius: 10).fill(Color(epHex: "EAD5AE").gradient)
                .overlay(alignment: .bottom) {
                    Text(card.sender).foregroundStyle(.black).font(.headline).padding(.bottom, 26)
                }
                .mask {
                    Canvas { context, size in
                        var p = Path()
                        p.move(to: .zero)
                        p.addLine(to: CGPoint(x: size.width/2, y: size.height * 0.54))
                        p.addLine(to: CGPoint(x: size.width, y: 0))
                        p.addLine(to: CGPoint(x: size.width, y: size.height))
                        p.addLine(to: CGPoint(x: 0, y: size.height))
                        p.closeSubpath()
                        context.fill(p, with: .color(.black))
                    }
                }
            EPFlap().fill(Color(epHex: "F8E5C4").gradient).frame(height: 125)
                .shadow(color: .black.opacity(0.18), radius: 4, y: 3)
                .overlay(alignment: .bottom) {
                    Text(verbatim: "E").font(.system(size: 28, weight: .bold, design: .serif)).foregroundStyle(.yellow)
                        .frame(width: 58, height: 58).background(Color(epHex: "992C25").gradient, in: Circle())
                        .overlay(Circle().inset(by: 5).stroke(.orange.opacity(0.7), lineWidth: 2))
                        .shadow(radius: 3, y: 2).offset(y: 20)
                }
                .rotation3DEffect(.degrees(opening && !reduced ? 174 : 0), axis: (1,0,0), anchor: .top)
                .opacity(opening ? 0 : 1).animation(reduced ? nil : .easeInOut(duration: 0.52), value: opening)
        }.frame(height: 208).padding(.top, 85)
            .animation(reduced ? nil : .easeOut(duration: 0.62).delay(0.42), value: opening)
            .accessibilityElement(children: .ignore).accessibilityLabel(epText("密封來信", "Sealed letter") + " " + card.sender)
    }
}

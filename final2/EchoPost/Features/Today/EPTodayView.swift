import SwiftUI

struct EPTodayView: View {
    @Environment(\.locale) private var interfaceLocale
    let store: EPStore
    @State private var showingGuide = false
    let create: (Bool) -> Void
    let open: (EPCard) -> Void
    let library: () -> Void
    private var recent: [EPCard] { Array(store.cards.lazy.filter { !$0.isDemo && !$0.isLocked && [.memory,.capsule].contains($0.kind) }.prefix(6)) }
    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment:.leading,spacing:32) {
                    Text("echo.").font(.system(.largeTitle, design: .serif).bold())
                        .foregroundStyle(EPStyle.green).accessibilityLabel("EchoPost")
                    EPPageHeading(title: String(localized: "今天，想留下什麼？", bundle: EPInterfaceLanguage.bundle),
                                  subtitle: Date.now.formatted(.dateTime.weekday(.wide).month(.wide).day().locale(interfaceLocale)))
                        .id("todayHeading")
                    if showingGuide {
                        EPGuidePrompt(message: epText("點「記錄此刻」開始。照片和錄音都可以略過。", "Tap the card below to start. Photos and sound are optional.")) {
                            showingGuide = false
                        }
                    }
                    Button { create(showingGuide) } label: {
                        VStack(spacing: 0) {
                            Color.clear.frame(height: 164).overlay {
                                Image("MetArt436535").resizable().scaledToFill()
                            }.clipped()
                                .accessibilityHidden(true)
                            HStack {
                            VStack(alignment:.leading,spacing:6) {
                                Text(String(localized: "記錄此刻", bundle: EPInterfaceLanguage.bundle)).epInterfaceFont(.title3.weight(.semibold), size: 20, style: .title3)
                                Text(String(localized: "製作你的聲音明信片", bundle: EPInterfaceLanguage.bundle)).epInterfaceFont(.subheadline, size: 15, style: .subheadline)
                            }
                            Spacer()
                            Image(systemName:"plus").font(.title2)
                        }.padding(EPInterface.Space.row).foregroundStyle(EPStyle.paper)
                        }.background(EPStyle.green).clipShape(RoundedRectangle(cornerRadius: EPInterface.Radius.hero))
                    }.buttonStyle(.plain).accessibilityIdentifier("createPostcard")
                    .guideHighlight(showingGuide)
                    if let memory = EPMemoryPostman.pick(from:store.cards), !recent.contains(where: { $0.id == memory.id }) {
                        VStack(alignment:.leading,spacing:12) {
                            Text(String(localized: "時光寄來的聲音", bundle: EPInterfaceLanguage.bundle)).epInterfaceFont(.headline, size: 17, style: .headline)
                            Button { open(memory) } label: { EPCompactRow(card:memory,store:store) }.buttonStyle(.plain)
                        }
                    }
                    if !recent.isEmpty {
                        EPJournal(cards: recent, store: store, open: open)
                        Button(String(localized: "查看全部收藏", bundle: EPInterfaceLanguage.bundle), systemImage: "rectangle.stack", action: library)
                            .epInterfaceFont(EPInterface.body, size: 16, style: .body)
                    }
                }.padding(EPInterface.pageInset).frame(maxWidth:760).frame(maxWidth:.infinity)
            }
            .onChange(of: showingGuide) { _, active in
                if active { proxy.scrollTo("todayHeading", anchor: .top) }
            }
        }.background(EPStyle.paper).navigationTitle("")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { showingGuide.toggle() } label: {
                    Label(showingGuide ? epText("結束導覽", "End guide") : epText("製作導覽", "Guide"), systemImage: "questionmark.circle.fill")
                        .labelStyle(.titleAndIcon).font(.headline).frame(minHeight: 44)
                }
                .accessibilityLabel(showingGuide ? epText("結束導覽", "End guide") : epText("開啟製作指引", "Start creation guide"))
            }
        }
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }
}


struct EPGuidePrompt: View {
    let message: String
    var step: EPWorkspaceStep? = nil
    @State private var collapsed = false
    let close: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Button { collapsed.toggle() } label: {
                    HStack(spacing: 8) {
                        Image(systemName: collapsed ? "chevron.right" : "chevron.down")
                        Image(systemName: "hand.tap.fill").accessibilityHidden(true)
                        Text(epText("下一步", "Next step")).font(.headline.bold())
                        if let step {
                            Text("\(step.rawValue + 2) / 6").font(.caption.monospacedDigit())
                        }
                    }.frame(maxWidth: .infinity, minHeight: 44, alignment: .leading).contentShape(Rectangle())
                }
                .accessibilityHint(collapsed ? epText("展開提示", "Show hint") : epText("收合提示", "Hide hint"))
                Button(action: close) {
                    Image(systemName: "xmark").frame(width: 44, height: 44).contentShape(Rectangle())
                }.accessibilityLabel(epText("結束導覽", "End guide"))
            }.buttonStyle(.plain).foregroundStyle(EPGuideColor.ink)
            if !collapsed {
                Text(message).font(.body.weight(.semibold))
                    .foregroundStyle(EPGuideColor.ink).fixedSize(horizontal: false, vertical: true)
                    .padding(.bottom, 12)
            }
        }
        .padding(.leading, 14).padding(.trailing, 6)
        .background(EPGuideColor.gold, in: RoundedRectangle(cornerRadius: 14))
        .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(EPGuideColor.ink, lineWidth: 2).allowsHitTesting(false) }
        .padding(.vertical, 4)
    }
}

private enum EPGuideColor {
    static let gold = Color(red: 1, green: 0.82, blue: 0.28)
    static let ink = Color(red: 0.055, green: 0.14, blue: 0.12)
}

extension View {
    func guideHighlight(_ active: Bool) -> some View {
        overlay(alignment: .topLeading) {
            if active {
                ZStack(alignment: .topLeading) {
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(EPGuideColor.ink, lineWidth: 7)
                        .overlay { RoundedRectangle(cornerRadius: 14).stroke(EPGuideColor.gold, lineWidth: 4) }
                    Image(systemName: "arrow.down.right")
                        .font(.system(size: 15, weight: .black))
                        .foregroundStyle(EPGuideColor.ink)
                        .frame(width: 28, height: 28)
                        .background(EPGuideColor.gold, in: Circle())
                        .overlay { Circle().strokeBorder(EPGuideColor.ink, lineWidth: 2) }
                        .offset(x: -10, y: -12)
                }
                .accessibilityHidden(true).allowsHitTesting(false)
            }
        }
    }
}

import SwiftUI
import MapKit
import UserNotifications

struct EPRootView: View {
    @Binding var pendingURL: URL?
    @AppStorage(EPPrivacy.key) private var privacy = false
    @State private var app = EPAppEnvironment()
    @Environment(\.locale) private var interfaceLocale
    @AppStorage("EchoPost.appearance") private var appearance = EPAppearance.system.rawValue
    @State private var startupError: String?
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showingLaunch = true
    @State private var envelopeOpened = false

    @State private var playbackRequest: String?

    var body: some View {
        let memories: [EPDailyMemory] = privacy ? [] : app.store.cards.filter { EPDailyMemory.eligible($0, uid: nil) }.map { EPDailyMemory($0) }
        let router = app.router
        ZStack {
            switch router.screen {
            case .compose(let card):
                EPComposeView(card: card, store: app.store, audio: app.audio,
                              guided: router.guidedCardID == card.id, onClose: router.close)
                    .id(card.id)
            case .detail(let card):
                EPDetailView(initial:card,store:app.store,audio:app.audio,onClose:router.close)
            case .main:
                TabView(selection: Binding(get: { router.tab }, set: { tab in
                    if tab == .create { create() } else { router.tab = tab }
                })) {
                    NavigationStack {
                        EPTodayView(store:app.store,create: create(guided:),open:router.open,library:router.showLibrary)
                    }.tabItem { Label(epText("今日", "Today"),systemImage:"house") }.tag(EPMainTab.today)
                    NavigationStack {
                        EPLibraryView(store:app.store,audio:app.audio,open:router.open)
                    }.tabItem { Label(String(localized: "收藏", bundle: EPInterfaceLanguage.bundle),systemImage:"square.grid.2x2") }.tag(EPMainTab.library)
                    Color.clear.tabItem { Label(String(localized: "製作", bundle: EPInterfaceLanguage.bundle), systemImage: "plus.circle") }.tag(EPMainTab.create)
                    NavigationStack {
                        EPPostHome(store: app.store, open: router.open)
                    }.tabItem { Label(epText("郵局", "Post Office"), systemImage: "envelope") }.tag(EPMainTab.post)
                    NavigationStack {
                        EPProfileScreen(store:app.store,audio:app.audio)
                    }.tabItem { Label(epText("我的", "Profile"),systemImage:"person") }.tag(EPMainTab.profile)
                }
                .id(interfaceLocale.identifier)
            }
        }
        .overlay {
            if showingLaunch && !reduceMotion {
                ZStack {
                    Color("EPLaunch").ignoresSafeArea()
                    VStack(spacing: 20) {
                        Image(systemName: envelopeOpened ? "envelope.open.fill" : "envelope.fill")
                            .font(.system(size: 62))
                            .contentTransition(.opacity)
                            .scaleEffect(envelopeOpened ? 1 : 0.72)
                            .offset(y: envelopeOpened ? 0 : 18)
                        Text("ECHO POST")
                            .font(.system(.headline, design: .serif))
                            .tracking(4)
                            .opacity(envelopeOpened ? 1 : 0)
                    }
                    .foregroundStyle(.white)
                }
                .accessibilityHidden(true)
                .transition(.opacity)
            }
        }
        .task {
            guard showingLaunch else { return }
            guard !reduceMotion else {
                showingLaunch = false
                return
            }
            do {
                try await Task.sleep(for: .milliseconds(120))
                withAnimation(.easeOut(duration: 0.45)) { envelopeOpened = true }
                try await Task.sleep(for: .milliseconds(680))
                withAnimation(.easeOut(duration: 0.3)) { showingLaunch = false }
            } catch { return }
        }
        .tint(EPStyle.green).foregroundStyle(EPStyle.ink)
        .preferredColorScheme(EPAppearance(rawValue:appearance)?.scheme)
        #if os(macOS)
        .frame(minWidth:700,minHeight:760)
        #endif
        .task {
            if UserDefaults.standard.object(forKey: "EchoPost.dailyReminder") != nil {
                UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["EchoPost.daily"])
                UserDefaults.standard.removeObject(forKey: "EchoPost.dailyReminder")
            }
            app.store.onRemove = { identifier in
                UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers:[identifier])
            }
            if let accountId = UserDefaults.standard.string(forKey:"EchoPost.pendingLocalAccountDeletion") {
                do {
                    try app.store.removeAccountData(accountId)
                    UserDefaults.standard.removeObject(forKey:"EchoPost.pendingLocalAccountDeletion")
                } catch { startupError = error.localizedDescription }
            }
        }
        .onChange(of:scenePhase) { _, phase in
            if phase != .active {
                if phase == .background { app.audio.cancelPendingRecording() }
                app.audio.finishRecording(); app.audio.stopPlayback()
            }
        }
        .task(id: memories) {
            guard app.store.error == nil else { return }
            await EPDailyMemory.publish(memories, mediaRoot: app.store.mediaRoot)
        }
        .onOpenURL { pendingURL = $0 }
        .task(id: pendingURL) {
            guard let url = pendingURL else { return }
            pendingURL = nil
            guard url.scheme == "echopost-memory", url.host == "daily" else { return }
            let id = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first { $0.name == "id" }?.value
            guard let card = app.store.cards.first(where: { $0.id == id && EPDailyMemory.eligible($0, uid: nil) }) else {
                router.showLibrary()
                return
            }
            app.audio.stopPlayback()
            router.open(card)
            playbackRequest = card.id
        }
        .task(id: playbackRequest) {
            guard let id = playbackRequest else { return }
            defer { if playbackRequest == id { playbackRequest = nil } }
            await Task.yield()
            guard !Task.isCancelled, case .detail(let card) = router.screen, card.id == id,
                  let url = app.store.fileURL(card.audioFile), FileManager.default.fileExists(atPath: url.path) else { return }
            app.audio.play(url)
        }
        .safeAreaInset(edge:.bottom) {
            if let startupError {
                HStack {
                    Text(startupError).font(.caption).foregroundStyle(.red)
                    Button(String(localized: "關閉", bundle: EPInterfaceLanguage.bundle)) { self.startupError = nil }
                }.padding().background(EPStyle.card)
            }
        }
    }
    private func create(guided: Bool = false) {
        app.audio.stopPlayback()
        app.router.create(sender:UserDefaults.standard.string(forKey:"EchoPost.nickname") ?? "", guided: guided)
    }
}

private struct EPPostHome: View {
    let store: EPStore
    let open: (EPCard) -> Void
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                    NavigationLink {
                        EPGooglePostView(store: store, card: nil, open: open)
                    } label: {
                        Label(epText("用序號領取明信片", "Redeem a postcard"), systemImage: "qrcode.viewfinder")
                    }.buttonStyle(EPPrimaryButton(filled: false))
                    NavigationLink {
                        EPMailbox(store: store, open: open)
                    } label: {
                        HStack {
                            Label(epText("收寄件匣", "Mailbox"), systemImage: "tray.2")
                            Spacer()
                            let unread = store.cards.filter { $0.receiptId?.hasPrefix("google-") == true && $0.openedAt == nil }.count
                            if unread > 0 { Text(epText("\(unread) 封未讀", "\(unread) unread")).font(.caption.bold()) }
                            Image(systemName: "chevron.right").accessibilityHidden(true)
                        }.padding().background(EPStyle.card, in: RoundedRectangle(cornerRadius: 16))
                    }
                Divider()
                Text(epText("寄出一封信", "Send a postcard")).font(.title2.bold())
                Text(epText("從收藏打開作品即可寄送。離線時可匯出 HTML 或圖片。", "Open a saved postcard to send it. HTML and image export work offline."))
                    .foregroundStyle(EPStyle.muted)
                ForEach(store.cards.lazy.filter { !$0.isDemo && !$0.isLocked && $0.kind == .memory }.prefix(3)) { card in
                    Button { open(card) } label: { EPCompactRow(card: card, store: store) }.buttonStyle(.plain)
                }
            }.padding().frame(maxWidth: 640)
        }.frame(maxWidth: .infinity).background(EPStyle.paper).navigationTitle(epText("郵局", "Post Office"))
    }
}

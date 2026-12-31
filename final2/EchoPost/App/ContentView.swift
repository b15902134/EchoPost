import SwiftUI
import LocalAuthentication
import WidgetKit

enum EPPrivacy {
    static let suite = "group.devplaceholder.O2A2IP2M.final2.daily"
    static let key = "EchoPost.requireUnlock"
    static func authenticate() async throws -> Bool {
        let context = LAContext()
        return try await context.evaluatePolicy(.deviceOwnerAuthentication,
            localizedReason: epText("解鎖 EchoPost 私人收藏", "Unlock your EchoPost collection"))
    }
}

struct EPPrivacySettings: View {
    @AppStorage(EPPrivacy.key) private var enabled = false
    @AppStorage("dailyStyle", store: UserDefaults(suiteName: EPPrivacy.suite)) private var style = 0
    @State private var working = false
    @State private var error: String?
    var body: some View {
        Section {
            Toggle(epText("使用裝置驗證鎖定 App", "Require device authentication"), isOn: Binding(
                get: { enabled }, set: { value in
                    working = true
                    Task {
                        defer { working = false }
                        do {
                            if try await EPPrivacy.authenticate() {
                                enabled = value
                                UserDefaults(suiteName: EPPrivacy.suite)?.set(value, forKey: EPPrivacy.key)
                                WidgetCenter.shared.reloadTimelines(ofKind: "DailyMemory")
                                error = nil
                            }
                        } catch { self.error = error.localizedDescription }
                    }
                })).disabled(working)
            Text(epText("離開 App 後會上鎖，並隱藏每日回憶。使用 Face ID、Touch ID 或裝置密碼解鎖。", "Locks after backgrounding and hides daily memories. Use Face ID, Touch ID or your passcode."))
                .font(.footnote).foregroundStyle(.secondary)
            if let error { Text(error) }
            Picker(epText("每日回憶外觀", "Widget style"), selection: $style) {
                Text(epText("滿版照片", "Full photo")).tag(0)
                Text(epText("拍立得", "Instant print")).tag(1)
                Text(epText("郵票", "Stamp")).tag(2)
                Text(epText("信封", "Envelope")).tag(3)
            }.onChange(of: style) { WidgetCenter.shared.reloadTimelines(ofKind: "DailyMemory") }
        }
    }
}

struct ContentView: View {
    @AppStorage(EPInterfaceLanguage.key) private var language = EPInterfaceLanguage.defaultCode
    @AppStorage(EPPrivacy.key) private var enabled = false
    @Environment(\.scenePhase) private var phase
    @State private var unlocked = false
    @State private var verifying = false
    @State private var error: String?
    @State private var pending: URL?
    @State private var generation = 0

    var body: some View {
        Group {
            if enabled && !unlocked {
                VStack(spacing: 22) {
                    Image(systemName: "lock.fill").font(.largeTitle)
                    Text("EchoPost").font(.largeTitle.bold())
                    Button(epText("解鎖收藏", "Unlock collection")) {
                        let attempt = generation
                        verifying = true
                        Task {
                            defer { verifying = false }
                            do {
                                let success = try await EPPrivacy.authenticate()
                                if attempt == generation && success { error = nil; unlocked = true }
                            } catch { self.error = error.localizedDescription }
                        }
                    }.buttonStyle(EPPrimaryButton()).disabled(verifying)
                    if let error { Text(error).font(.footnote) }
                }.padding(32).frame(maxWidth: 420)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(EPStyle.paper.ignoresSafeArea())
                    .onOpenURL { if $0.scheme == "echopost-memory" { pending = $0 } }
            } else {
                EPRootView(pendingURL: $pending).epInterfaceFont()
                    .background(Color("EPLaunch").ignoresSafeArea())
            }
        }
        .environment(\.locale, Locale(identifier: language))
        .onChange(of: phase) { _, value in
            if value == .background {
                generation += 1
                unlocked = false
            }
        }
        .onChange(of: enabled) { _, value in unlocked = value && phase != .background }
    }
}

#Preview { ContentView() }

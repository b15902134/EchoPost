import SwiftUI

struct EPProfileScreen: View {
    let store: EPStore
    let audio: EPAudio
    @AppStorage("EchoPost.nickname") private var nickname = ""
    private var count: Int { store.cards.filter { !$0.isDemo && [.memory,.capsule].contains($0.kind) }.count }
    var body: some View {
        List {
            Section {
                VStack(alignment:.leading,spacing:10) {
                    Text(nickname.isEmpty ? String(localized: "聲音收藏家", bundle: EPInterfaceLanguage.bundle) : nickname).epInterfaceFont(.title2.weight(.semibold), size: 22, style: .title2)
                    Text(verbatim: epText("\(count) 封私人回憶", count == 1 ? "1 memory" : "\(count) memories")).foregroundStyle(EPStyle.muted)
                }.padding(.vertical,20)
            }
            Section {
                NavigationLink { EPYearReview(store: store, audio: audio) } label: {
                    Label(epText("聲音年鑑", "Sound yearbook"), systemImage: "chart.bar")
                }
                NavigationLink { EPMemoryMap(store: store, audio: audio) } label: {
                    Label(epText("旅行足跡", "Travel map"), systemImage: "globe.asia.australia")
                }
            }
            Section(String(localized: "偏好與備份", bundle: EPInterfaceLanguage.bundle)) {
                NavigationLink(String(localized: "設定與備份", bundle: EPInterfaceLanguage.bundle)) { EPProfileView(store:store,audio:audio) }
                EPInterfaceLanguagePicker()
                EPAppearancePicker()
                EPPostalSoundSetting()
                NavigationLink(EPPolicyView.title) { EPPolicyView() }
            }
        }.scrollContentBackground(.hidden).background(EPStyle.paper).navigationTitle("")
    }
}

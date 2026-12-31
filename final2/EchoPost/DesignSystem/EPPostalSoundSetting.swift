import SwiftUI

struct EPPostalSoundSetting: View {
    @AppStorage("EchoPost.mutePostalSound") private var mute = false
    var body: some View {
        Toggle(String(localized: "開啟信紙音效", bundle: EPInterfaceLanguage.bundle), isOn: Binding(get: { !mute }, set: { mute = !$0 }))
    }
}

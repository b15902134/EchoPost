import SwiftUI
import TipKit

@main
struct MyApp: App {
    init() {
        EPFontFiles.registerSavedFonts()
        do {
            try Tips.configure()
        } catch {
            print("TipKit: \(error.localizedDescription)")
        }
    }

    var body: some Scene {
        WindowGroup("EchoPost") { ContentView() }
    }
}

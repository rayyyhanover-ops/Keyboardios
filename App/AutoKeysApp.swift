import SwiftUI

@main
struct AutoKeysApp: App {
    @State private var text = ""
    var body: some Scene {
        WindowGroup {
            VStack(alignment: .leading, spacing: 14) {
                Text("AutoKeys").font(.largeTitle).bold()
                Text("Settings > General > Keyboard > Keyboards > Add New Keyboard > AutoKeys. Phir globe dabakar AutoKeys select karo. Upar ••• menu me Auto Alpha / Auto Number on karo.")
                TextField("Yahan test karo", text: $text)
                    .textFieldStyle(.roundedBorder)
            }.padding()
        }
    }
}

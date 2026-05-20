import SwiftUI

@main
struct PasteSanitizerApp: App {
    @StateObject private var engine = SanitizerEngine()

    var body: some Scene {
        MenuBarExtra {
            ContentView()
                .environmentObject(engine)
        } label: {
            Image(systemName: "scissors")
        }
        .menuBarExtraStyle(.window)
    }
}

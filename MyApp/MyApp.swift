import SwiftUI

@main struct MyApp: App {
    @State private var appState = AppState()
    /// Active Trek / After Trek services (Wyld-Active-Trek module).
    @State private var trekEnvironment: AppEnvironment

    init() {
        FontRegistrar.registerBundledFonts()
        _trekEnvironment = State(initialValue: AppEnvironment())
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(appState)
                .environment(trekEnvironment)
        }
    }
}

import SwiftUI

// The app entry point. Creates the shared app data and shows ContentView.
@main struct MyApp: App {
    @State private var appState = AppState()
    // Active Trek / After Trek services (Wyld-Active-Trek module).
    @State private var trekEnvironment: AppEnvironment

    init() {
        // Loads the onboarding fonts.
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

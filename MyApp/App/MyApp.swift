import SwiftUI

// The app entry point. Creates the shared app data and shows ContentView.
@main struct MyApp: App {
    @State private var appState = AppState()
    // Active Trek / After Trek services (Wyld-Active-Trek module).
    @State private var trekEnvironment: AppEnvironment

    init() {
        // Loads the onboarding fonts.
        FontRegistrar.registerBundledFonts()
        // Trails for every trek in the app: mapped ones plus GPS-only ones (WyldTrailCatalog).
        _trekEnvironment = State(initialValue: AppEnvironment(trails: WyldTrailCatalog()))
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(appState)
                .environment(trekEnvironment)
        }
    }
}

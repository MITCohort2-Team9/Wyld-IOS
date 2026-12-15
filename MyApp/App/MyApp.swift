import SwiftUI

// The app entry point. Creates the shared app data and shows ContentView.
@main struct MyApp: App {
    @State private var appState = AppState()
    // Name, photo and interests shown on the Profile.
    @State private var profile = UserProfile()
    // Active Trek / After Trek services (Wyld-Active-Trek module).
    @State private var trekEnvironment: AppEnvironment

    init() {
        // Loads the onboarding fonts.
        FontRegistrar.registerBundledFonts()
        // Loads the Jersey 10 pixel font used on completed tickets.
        AppFonts.register()
        // Trails for every trek in the app: mapped ones plus GPS-only ones (WyldTrailCatalog).
        _trekEnvironment = State(initialValue: AppEnvironment(trails: WyldTrailCatalog()))
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(appState)
                .environment(profile)
                .environment(trekEnvironment)
        }
    }
}

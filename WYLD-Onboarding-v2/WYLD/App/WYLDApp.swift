import SwiftUI
#if canImport(GoogleSignIn)
import GoogleSignIn
#endif

/// App entry point. If your project already has an `@main` App struct,
/// don't add this file: copy the body of `WindowGroup` into yours instead
/// (create `UserPreferences` once and pass it with `.environment`).
@main
struct WYLDApp: App {
    @State private var preferences = UserPreferences()

    var body: some Scene {
        WindowGroup {
            AppRootView()
                .environment(preferences)
                #if canImport(GoogleSignIn)
                .onOpenURL { GIDSignIn.sharedInstance.handle($0) }
                #endif
        }
    }
}

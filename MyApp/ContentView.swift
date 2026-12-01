import SwiftUI

/// Onboarding (WYLD-Onboarding) on first launch, then the tab app.
struct ContentView: View {
    @AppStorage("wyld.onboardingComplete") private var onboardingComplete = false
    @State private var onboarding = OnboardingModel()

    var body: some View {
        Group {
            if onboardingComplete {
                RootTabView()
                    .transition(.opacity)
            } else {
                OnboardingFlow(model: onboarding)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.4), value: onboardingComplete)
        .onChange(of: onboarding.stage) { _, stage in
            if stage == .finished { onboardingComplete = true }
        }
        .onChange(of: onboardingComplete) { _, complete in
            // Shown again (Debug "Show onboarding again"): restart from the splash.
            if !complete { onboarding = OnboardingModel() }
        }
    }
}

#Preview {
    ContentView()
        .environment(AppState())
        .environment(AppEnvironment())
}

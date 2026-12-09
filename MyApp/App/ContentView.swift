import SwiftUI

// Onboarding (WYLD-Onboarding) on first launch, then the tab app.
struct ContentView: View {
    @AppStorage("wyld.onboardingComplete") private var onboardingComplete = false
    @State private var onboarding = OnboardingModel()
    @Environment(UserProfile.self) private var profile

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
            if stage == .finished {
                profile.adoptOnboarding(name: onboarding.userName, interests: onboarding.selectedInterests)
                onboardingComplete = true
            }
        }
        #if DEBUG
        .task {
            guard DebugLaunch.is("interests") else { return }
            try? await Task.sleep(for: .seconds(3))   // after the splash
            onboarding.stage = .interests
        }
        #endif
        .onChange(of: onboardingComplete) { _, complete in
            // Shown again (Debug "Show onboarding again"): restart from the splash.
            if !complete { onboarding = OnboardingModel() }
        }
    }
}

#Preview {
    ContentView()
        .environment(AppState())
        .environment(UserProfile())
        .environment(AppEnvironment())
}

import SwiftUI
import Observation

/// Top-level switch between onboarding and the main app.
/// Onboarding is shown only until `UserPreferences.hasCompletedOnboarding`
/// is true; after that, relaunching goes straight to Home.
struct AppRootView: View {
    @Environment(UserPreferences.self) private var preferences
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if preferences.hasCompletedOnboarding {
                HomePlaceholderView()
                    .transition(.opacity)
            } else {
                OnboardingFlowView()
                    .transition(.opacity)
            }
        }
        .animation(reduceMotion ? .easeOut(duration: 0.2) : .easeInOut(duration: 0.45),
                   value: preferences.hasCompletedOnboarding)
    }
}

/// Screens reachable inside the setup part of onboarding (after the intro story).
enum SetupRoute: Hashable {
    case signUp, login
    case interests(page: Int)     // 1 or 2
    case location
}

/// Navigation state for onboarding: the cinematic phases (splash → story)
/// followed by a NavigationStack for account → interests → location.
@MainActor
@Observable
final class OnboardingCoordinator {
    enum Phase: Equatable { case splash, introduction, setup }

    var phase: Phase = .splash
    var path: [SetupRoute] = []

    func finishSplash() { phase = .introduction }
    func finishIntroduction() { phase = .setup }

    /// After any successful sign-in (Apple, Google, email or debug skip),
    /// continue to interests. Back from interests returns to the account screen.
    func didAuthenticate() { path = [.interests(page: 1)] }

    func show(_ route: SetupRoute) { path.append(route) }

    func back() { if !path.isEmpty { path.removeLast() } }
}

import SwiftUI

/// Splash → About WYLD story → Create account / Login → Choose interests
/// (2 pages) → Share location → onboarding complete (Home).
struct OnboardingFlowView: View {
    @Environment(UserPreferences.self) private var preferences
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var coordinator = OnboardingCoordinator()
    @State private var auth = AuthenticationService()

    var body: some View {
        ZStack {
            switch coordinator.phase {
            case .splash:
                SplashView(onFinished: { coordinator.finishSplash() })
                    .transition(.opacity)
            case .introduction:
                IntroContainerView(onGetStarted: { coordinator.finishIntroduction() })
                    .transition(.opacity)
            case .setup:
                setup
                    .transition(reduceMotion ? .opacity : .move(edge: .trailing).combined(with: .opacity))
            }
        }
        .animation(reduceMotion ? .easeOut(duration: 0.2) : .easeInOut(duration: 0.5), value: coordinator.phase)
    }

    private var setup: some View {
        @Bindable var coordinator = coordinator
        return NavigationStack(path: $coordinator.path) {
            GetStartedView(auth: auth,
                           onAuthenticated: { authenticated($0) },
                           onEmail: { coordinator.show(.signUp) },
                           onSignIn: { coordinator.show(.login) })
                .navigationDestination(for: SetupRoute.self) { route in
                    destination(for: route)
                        .toolbar(.hidden, for: .navigationBar)   // each screen draws its own header
                }
                .toolbar(.hidden, for: .navigationBar)
        }
    }

    @ViewBuilder
    private func destination(for route: SetupRoute) -> some View {
        switch route {
        case .signUp:
            SignUpView(auth: auth, onAuthenticated: { authenticated($0) },
                       onSwitchToLogin: { coordinator.path = [.login] }, onBack: { coordinator.back() })
        case .login:
            LoginView(auth: auth, onAuthenticated: { authenticated($0) },
                      onSwitchToSignUp: { coordinator.path = [.signUp] }, onBack: { coordinator.back() })
        case .interests(let page):
            InterestsView(page: page,
                          onBack: { coordinator.back() },
                          onNext: { coordinator.show(page == 1 ? .interests(page: 2) : .location) })
        case .location:
            LocationPermissionView(onBack: { coordinator.back() },
                                   onFinish: { preferences.completeOnboarding() })
        }
    }

    private func authenticated(_ user: AuthenticatedUser) {
        preferences.signedIn(user)
        coordinator.didAuthenticate()
    }
}

#Preview {
    OnboardingFlowView().environment(UserPreferences())
}

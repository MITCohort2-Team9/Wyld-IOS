import SwiftUI

/// Root of onboarding: splash → welcome/auth → interests → location → app.
struct OnboardingFlow: View {
    @State private var model: OnboardingModel

    /// Pass a pre-configured model to start on a specific screen (used by previews).
    init(model: OnboardingModel = OnboardingModel()) {
        _model = State(initialValue: model)
    }

    var body: some View {
        Group {
            switch model.stage {
            case .splash:
                SplashView()
            case .auth:
                NavigationStack(path: $model.authPath) {
                    WelcomeView()
                        .paperBackground()
                        .navigationDestination(for: AuthRoute.self) { route in
                            destination(for: route).paperBackground()
                        }
                }
            case .interests:
                InterestsView().paperBackground()
            case .location:
                LocationPermissionView().paperBackground()
            case .finished:
                FinishedView()
            }
        }
        .transition(.opacity)
        .animation(.easeInOut(duration: 0.4), value: model.stage)
        .tint(WyldTheme.forest)
        .environment(model)
    }

    @ViewBuilder
    private func destination(for route: AuthRoute) -> some View {
        switch route {
        case .socialAuth: SocialAuthView()
        case .signIn: EmailSignInView()
        case .resetPassword: ResetPasswordView()
        case .checkEmail(let email): CheckEmailView(email: email)
        case .createAccount: CreateAccountView()
        }
    }
}

/// End of onboarding. Replace with the app's main screen.
private struct FinishedView: View {
    @Environment(OnboardingModel.self) private var model

    var body: some View {
        VStack(spacing: 24) {
            Image("WelcomeMountain")
                .resizable()
                .scaledToFit()
                .frame(maxWidth: .infinity)
                .frame(height:600)
                .clipped()

            Button("Start over") {
                model.restart()
            }
            .buttonStyle(.wyld(.secondary))
            .padding(.horizontal, WyldTheme.horizontalPadding)
        }
    }
}

#Preview("Full flow") {
    OnboardingFlow()
}

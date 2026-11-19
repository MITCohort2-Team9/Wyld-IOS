import SwiftUI

/// Sign in with email (opened from "Already have an account? Sign in").
/// Uses the same validated form as sign-up; real sign-in happens in the
/// `AuthBackend` (INTEGRATION POINT).
struct LoginView: View {
    let auth: AuthenticationService
    let onAuthenticated: (AuthenticatedUser) -> Void
    let onSwitchToSignUp: () -> Void
    let onBack: () -> Void

    var body: some View {
        EmailAuthForm(mode: .login, auth: auth, onAuthenticated: onAuthenticated,
                      onSwitchMode: onSwitchToSignUp, onBack: onBack)
    }
}

#Preview {
    LoginView(auth: AuthenticationService(), onAuthenticated: { _ in }, onSwitchToSignUp: {}, onBack: {})
}

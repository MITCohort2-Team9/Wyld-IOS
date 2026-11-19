import SwiftUI

/// Create an account with email. Real account creation happens in the
/// `AuthBackend` (INTEGRATION POINT). Until one is connected, submitting
/// shows a clear error and never pretends to succeed.
struct SignUpView: View {
    let auth: AuthenticationService
    let onAuthenticated: (AuthenticatedUser) -> Void
    let onSwitchToLogin: () -> Void
    let onBack: () -> Void

    var body: some View {
        EmailAuthForm(mode: .signUp, auth: auth, onAuthenticated: onAuthenticated,
                      onSwitchMode: onSwitchToLogin, onBack: onBack)
    }
}

/// Shared email form used by sign-up and login.
struct EmailAuthForm: View {
    enum Mode { case signUp, login }

    let mode: Mode
    let auth: AuthenticationService
    let onAuthenticated: (AuthenticatedUser) -> Void
    let onSwitchMode: () -> Void
    let onBack: () -> Void

    @State private var email = ""
    @State private var password = ""
    @State private var showValidation = false
    @State private var succeeded = false
    @FocusState private var focused: Field?
    private enum Field { case email, password }

    private var emailError: String? {
        AuthenticationService.isValidEmail(email) ? nil : "Enter a valid email address."
    }
    private var passwordError: String? {
        switch mode {
        case .signUp: password.count >= 8 ? nil : "Use at least 8 characters."
        case .login: password.isEmpty ? "Enter your password." : nil
        }
    }
    private var isValid: Bool { emailError == nil && passwordError == nil }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            BackBar(onBack: onBack)

            ScrollView {
                VStack(alignment: .leading, spacing: WYLD.Spacing.m) {
                    Text(mode == .signUp ? "Create your account" : "Welcome back")
                        .font(.system(.largeTitle, design: .serif).weight(.semibold))
                        .foregroundStyle(WYLD.Palette.forest)
                        .accessibilityAddTraits(.isHeader)
                    Text(mode == .signUp ? "Save trails, track your journeys and share what you find."
                                         : "Sign in to pick up where you left off.")
                        .font(.subheadline)
                        .foregroundStyle(WYLD.Palette.mutedGrey)

                    field(title: "Email", error: showValidation ? emailError : nil) {
                        TextField("you@example.com", text: $email)
                            .textContentType(.emailAddress)
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .focused($focused, equals: .email)
                            .submitLabel(.next)
                            .onSubmit { focused = .password }
                    }
                    field(title: "Password", error: showValidation ? passwordError : nil) {
                        SecureField(mode == .signUp ? "At least 8 characters" : "Password", text: $password)
                            .textContentType(mode == .signUp ? .newPassword : .password)
                            .focused($focused, equals: .password)
                            .submitLabel(.go)
                            .onSubmit(submit)
                    }

                    if case .failed(let message) = auth.status {
                        Label(message, systemImage: "exclamationmark.circle")
                            .font(.footnote)
                            .foregroundStyle(Color(hex: 0xB42318))
                    }

                    Button(action: submit) {
                        HStack(spacing: WYLD.Spacing.xs) {
                            if auth.status == .working { ProgressView().tint(.white) }
                            else if succeeded { Image(systemName: "checkmark") }
                            Text(buttonTitle)
                        }
                    }
                    .buttonStyle(WYLDPrimaryButtonStyle())
                    .disabled(auth.status == .working || succeeded)
                    .padding(.top, WYLD.Spacing.xs)

                    HStack(spacing: 4) {
                        Text(mode == .signUp ? "Already have an account?" : "New to WYLD?")
                            .foregroundStyle(WYLD.Palette.mutedGrey)
                        Button(mode == .signUp ? "Sign in" : "Create an account", action: onSwitchMode)
                            .fontWeight(.semibold)
                            .foregroundStyle(WYLD.Palette.forest)
                            .frame(minHeight: 44)
                    }
                    .font(.footnote)
                    .frame(maxWidth: .infinity)
                }
                .padding(.horizontal, WYLD.Spacing.margin)
                .padding(.top, WYLD.Spacing.l)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .background(WYLD.Palette.cream.ignoresSafeArea())
        .onAppear { auth.status = .idle; focused = .email }
    }

    private var buttonTitle: String {
        if succeeded { return "Signed in" }
        return mode == .signUp ? "Create account" : "Sign in"
    }

    private func field<Content: View>(title: String, error: String?, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.footnote.weight(.semibold)).foregroundStyle(WYLD.Palette.charcoal)
            content()
                .font(.body)
                .padding(.horizontal, 14)
                .frame(minHeight: 50)
                .background(.white, in: RoundedRectangle(cornerRadius: WYLD.Radius.control, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: WYLD.Radius.control, style: .continuous)
                    .strokeBorder(error == nil ? WYLD.Palette.charcoal.opacity(0.12) : Color(hex: 0xB42318)))
            if let error {
                Text(error).font(.caption).foregroundStyle(Color(hex: 0xB42318))
            }
        }
    }

    private func submit() {
        showValidation = true
        guard isValid else { return }
        focused = nil
        Task {
            guard let user = await auth.email(signUp: mode == .signUp, email: email, password: password) else { return }
            withAnimation(WYLD.Motion.standard) { succeeded = true }
            try? await Task.sleep(for: .seconds(0.6))     // brief success state before moving on
            onAuthenticated(user)
        }
    }
}

/// Minimal header with a 44 pt back button, used by the email screens.
struct BackBar: View {
    let onBack: () -> Void
    var body: some View {
        HStack {
            Button(action: onBack) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(WYLD.Palette.charcoal)
                    .frame(width: 36, height: 36)
                    .background(Circle().fill(WYLD.Palette.charcoal.opacity(0.06)))
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Go back")
            Spacer()
        }
        .padding(.horizontal, WYLD.Spacing.margin - 8)
    }
}

#Preview {
    SignUpView(auth: AuthenticationService(), onAuthenticated: { _ in }, onSwitchToLogin: {}, onBack: {})
}

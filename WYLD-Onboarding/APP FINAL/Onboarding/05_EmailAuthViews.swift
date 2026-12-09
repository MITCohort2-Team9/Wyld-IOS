import SwiftUI

// MARK: - Shared layout

/// Title, subtitle and form content aligned to the leading edge, with an optional pinned footer.
private struct EmailAuthScaffold<Content: View, Footer: View>: View {
    let title: LocalizedStringKey
    var subtitle: LocalizedStringKey? = nil
    @ViewBuilder var content: Content
    @ViewBuilder var footer: Footer

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        // These forms are short, so they render without a ScrollView; otherwise focusing a
        // field scrolls the title away. Accessibility text sizes get a ScrollView so nothing is cut off.
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                ScrollView { form }
                    .scrollDismissesKeyboard(.immediately)
            } else {
                form
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        // "Done" button above the keyboard to hide it (Return also hides it).
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { dismissKeyboard() }
                    .fontWeight(.semibold)
            }
        }
        // The forms sit near the top, so the keyboard never covers them. Ignoring it
        // stops the layout from jumping.
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .safeAreaInset(edge: .bottom) {
            footer
                .font(NewspaperFont.font(.footnote))
                .padding(.bottom, 12)
        }
        .onDisappear { dismissKeyboard() }
    }

    private var form: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title)
                .font(WyldType.display(30, relativeTo: .title2))
                .padding(.bottom, subtitle == nil ? 24 : 0)
            if let subtitle {
                Text(subtitle)
                    .font(NewspaperFont.font(.footnote))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 6)
                    .padding(.bottom, 24)
            }

            content
        }
        .padding(.horizontal, WyldTheme.horizontalPadding)
        .padding(.top, 8)
    }
}

/// "New to WYLD? Create account" style footer.
private struct FooterLink: View {
    let prompt: LocalizedStringKey
    let action: LocalizedStringKey
    let perform: () -> Void

    var body: some View {
        HStack(spacing: 4) {
            Text(prompt)
                .foregroundStyle(.secondary)
            Button(action) {
                dismissKeyboard()
                perform()
            }
            .fontWeight(.semibold)
            .foregroundStyle(WyldTheme.forest)
            .buttonStyle(.plain)
        }
    }
}

/// Primary button that swaps its label for a spinner while `isLoading`.
/// It stays tappable; each screen validates its form when tapped.
private struct SubmitButton: View {
    let title: LocalizedStringKey
    let isLoading: Bool
    let action: () -> Void

    var body: some View {
        Button {
            dismissKeyboard()
            action()
        } label: {
            if isLoading {
                ProgressView()
                    .controlSize(.small)
                    .tint(.white)
            } else {
                Text(title)
            }
        }
        .buttonStyle(.wyld(.primary))
        .accessibilityLabel(title)
        .allowsHitTesting(!isLoading)
    }
}

private func isPlausibleEmail(_ email: String) -> Bool {
    let parts = email.trimmingCharacters(in: .whitespaces).split(separator: "@")
    return parts.count == 2 && parts[1].contains(".")
}

private let invalidEmailMessage: LocalizedStringKey = "Enter a valid email address."

// MARK: - OB/03S, OB/03Sx: Sign in

struct EmailSignInView: View {
    @Environment(OnboardingModel.self) private var model
    @State private var email = ""
    @State private var password = ""
    @State private var isLoading = false
    @State private var emailError: LocalizedStringKey?
    @State private var passwordError: LocalizedStringKey?

    var body: some View {
        EmailAuthScaffold(title: "Sign in", subtitle: "Use the email you signed up with.") {
            VStack(alignment: .leading, spacing: 16) {
                LabeledField(label: "Email", error: emailError) {
                    TextField("aarav@example.com", text: $email)
                        .emailInputStyle()
                }
                LabeledField(label: "Password", error: passwordError) {
                    PasswordField(text: $password)
                }
            }
            .onChange(of: email) { emailError = nil }
            .onChange(of: password) { passwordError = nil }

            Button("Forgot password?") {
                dismissKeyboard()
                model.authPath.append(.resetPassword)
            }
            .font(NewspaperFont.font(.caption).weight(.semibold))
            .foregroundStyle(WyldTheme.forest)
            .buttonStyle(.plain)
            .frame(maxWidth: .infinity, alignment: .trailing)
            .padding(.top, 10)
            .padding(.bottom, 24)

            SubmitButton(title: "Sign in", isLoading: isLoading, action: signIn)
        } footer: {
            FooterLink(prompt: "New to WYLD?", action: "Create account") {
                model.authPath.append(.createAccount)
            }
        }
    }

    private func signIn() {
        emailError = isPlausibleEmail(email) ? nil : invalidEmailMessage
        passwordError = password.isEmpty ? "Enter your password." : nil
        guard emailError == nil, passwordError == nil else { return }

        isLoading = true
        Task {
            do {
                try await model.authService.signIn(email: email, password: password)
                model.didAuthenticate()
            } catch {
                withAnimation {
                    passwordError = "That email and password don't match. Try again or reset your password."
                }
            }
            isLoading = false
        }
    }
}

// MARK: - OB/03F: Reset password

struct ResetPasswordView: View {
    @Environment(OnboardingModel.self) private var model
    @State private var email = ""
    @State private var isLoading = false
    @State private var emailError: LocalizedStringKey?

    var body: some View {
        EmailAuthScaffold(
            title: "Reset your password",
            subtitle: "Enter your email and we'll send a link to set a new password."
        ) {
            LabeledField(label: "Email", error: emailError) {
                TextField("aarav@example.com", text: $email)
                    .emailInputStyle()
            }
            .onChange(of: email) { emailError = nil }
            .padding(.bottom, 24)

            SubmitButton(title: "Send reset link", isLoading: isLoading, action: sendLink)
        } footer: {
            EmptyView()
        }
    }

    private func sendLink() {
        guard isPlausibleEmail(email) else {
            emailError = invalidEmailMessage
            return
        }
        isLoading = true
        Task {
            try? await model.authService.sendPasswordReset(to: email)
            isLoading = false
            model.authPath.append(.checkEmail(email))
        }
    }
}

// MARK: - OB/03F2: Check your email

struct CheckEmailView: View {
    @Environment(OnboardingModel.self) private var model
    let email: String
    @State private var didResend = false

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            Image("mail_illustration")
                .resizable()
                .frame(width: 96, height: 96)
                .accessibilityHidden(true)
                .padding(.bottom, 20)

            Text("Check your email")
                .font(WyldType.display(30, relativeTo: .title2))
            Text("We sent a reset link to \(email). It expires in 30 minutes.")
                .font(NewspaperFont.font(.footnote))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.top, 6)
                .padding(.bottom, 32)

            Button("Back to sign in") {
                backToSignIn()
            }
            .buttonStyle(.wyld(.primary))

            Button(didResend ? "Link sent again" : "Resend link") {
                Task {
                    try? await model.authService.sendPasswordReset(to: email)
                    didResend = true
                }
            }
            .font(NewspaperFont.font(.footnote).weight(.semibold))
            .foregroundStyle(WyldTheme.forest)
            .buttonStyle(.plain)
            .padding(.top, 16)

            Spacer()
            Spacer()
        }
        .padding(.horizontal, WyldTheme.horizontalPadding)
    }

    /// Pops back to the Sign in screen, or pushes one if this flow didn't start there.
    private func backToSignIn() {
        if let index = model.authPath.lastIndex(of: .signIn) {
            model.authPath.removeSubrange((index + 1)...)
        } else {
            model.authPath = [.signIn]
        }
    }
}

// MARK: - OB/03U: Create account

struct CreateAccountView: View {
    @Environment(OnboardingModel.self) private var model
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var isLoading = false
    @State private var nameError: LocalizedStringKey?
    @State private var emailError: LocalizedStringKey?
    @State private var passwordError: LocalizedStringKey?

    var body: some View {
        EmailAuthScaffold(title: "Create your account") {
            VStack(alignment: .leading, spacing: 16) {
                LabeledField(label: "Name", error: nameError) {
                    TextField("Aarav", text: $name)
                        .textContentType(.name)
                        .textFieldStyle(.plain)
                }
                LabeledField(label: "Email", error: emailError) {
                    TextField("aarav@example.com", text: $email)
                        .emailInputStyle()
                }
                VStack(alignment: .leading, spacing: 6) {
                    LabeledField(label: "Password", error: passwordError) {
                        PasswordField(text: $password, isNewPassword: true)
                    }
                    if passwordError == nil {
                        Text("At least 8 characters")
                            .font(NewspaperFont.font(.caption2))
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .onChange(of: name) { nameError = nil }
            .onChange(of: email) { emailError = nil }
            .onChange(of: password) { passwordError = nil }
            .padding(.bottom, 24)

            SubmitButton(title: "Create account", isLoading: isLoading, action: createAccount)
        } footer: {
            FooterLink(prompt: "Already have an account?", action: "Sign in") {
                // Swap this screen for Sign in rather than stacking another copy.
                if model.authPath.last == .createAccount {
                    model.authPath.removeLast()
                }
                if model.authPath.last != .signIn {
                    model.authPath.append(.signIn)
                }
            }
        }
    }

    private func createAccount() {
        nameError = name.trimmingCharacters(in: .whitespaces).isEmpty ? "Enter your name." : nil
        emailError = isPlausibleEmail(email) ? nil : invalidEmailMessage
        passwordError = password.count < 8 ? "Password must be at least 8 characters." : nil
        guard nameError == nil, emailError == nil, passwordError == nil else { return }

        isLoading = true
        Task {
            do {
                try await model.authService.createAccount(name: name, email: email, password: password)
                model.userName = name
                model.didAuthenticate()
            } catch {
                isLoading = false
            }
        }
    }
}

#Preview("Sign in") {
    OnboardingFlow(model: OnboardingModel(stage: .auth, authPath: [.signIn]))
}

#Preview("Reset password") {
    OnboardingFlow(model: OnboardingModel(stage: .auth, authPath: [.signIn, .resetPassword]))
}

#Preview("Check email") {
    OnboardingFlow(model: OnboardingModel(
        stage: .auth,
        authPath: [.signIn, .resetPassword, .checkEmail("aarav@example.com")]
    ))
}

#Preview("Create account") {
    OnboardingFlow(model: OnboardingModel(stage: .auth, authPath: [.createAccount]))
}

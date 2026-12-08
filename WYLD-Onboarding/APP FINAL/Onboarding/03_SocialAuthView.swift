import SwiftUI

/// OB/03, OB/03L (loading) and OB/03E (error): Apple / Google sign-in.
struct SocialAuthView: View {
    private enum Provider { case apple, google }

    @Environment(OnboardingModel.self) private var model
    @State private var inFlight: Provider?
    @State private var errorMessage: LocalizedStringKey?

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            Text("Welcome to\nWYLD")
                .font(WyldType.display(30, relativeTo: .title2))
                .multilineTextAlignment(.center)
                .padding(.bottom, 32)

            VStack(spacing: 12) {
                Button {
                    signIn(with: .apple)
                } label: {
                    if inFlight == .apple {
                        HStack(spacing: 8) {
                            ProgressView()
                                .controlSize(.small)
                                .tint(.white)
                            Text("Signing in…")
                        }
                    } else {
                        Label("Continue with Apple", systemImage: "apple.logo")
                    }
                }
                .buttonStyle(.wyld(.apple))

                Button {
                    signIn(with: .google)
                } label: {
                    HStack(spacing: 8) {
                        if inFlight == .google {
                            ProgressView().controlSize(.small)
                        } else {
                            // Official multicolour Google "G" (vector, from Figma's Google logo).
                            Image("google_logo")
                                .resizable()
                                .scaledToFit()
                                .frame(width: 18, height: 18)
                                .accessibilityHidden(true)
                        }
                        Text(inFlight == .google ? "Signing in…" : "Continue with Google")
                    }
                }
                .buttonStyle(.wyld(.google))
            }
            .disabled(inFlight != nil)

            HStack(spacing: 4) {
                Text("Already have an account?")
                    .foregroundStyle(.secondary)
                Button("Sign in") {
                    model.authPath.append(.signIn)
                }
                .fontWeight(.semibold)
                .foregroundStyle(WyldTheme.forest)
                .buttonStyle(.plain)
            }
            .font(NewspaperFont.font(.footnote))
            .padding(.top, 20)
            .disabled(inFlight != nil)

            if let errorMessage {
                Text(errorMessage)
                    .font(NewspaperFont.font(.footnote))
                    .foregroundStyle(WyldTheme.error)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(WyldTheme.error.opacity(0.08), in: .rect(cornerRadius: 12))
                    .padding(.top, 24)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }

            Spacer()

            // Markdown links open in Safari. Replace the placeholder URLs with WYLD's real pages.
            Text("By continuing you agree to WYLD's [Terms](https://example.com/terms) and [Privacy Policy](https://example.com/privacy).")
                .font(NewspaperFont.font(.caption2))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.bottom, 12)
        }
        .padding(.horizontal, WyldTheme.horizontalPadding)
        .animation(.default, value: inFlight)
        .animation(.default, value: errorMessage == nil)
    }

    private func signIn(with provider: Provider) {
        inFlight = provider
        errorMessage = nil
        Task {
            do {
                switch provider {
                case .apple: try await model.authService.signInWithApple()
                case .google: try await model.authService.signInWithGoogle()
                }
                model.didAuthenticate()
            } catch {
                errorMessage = switch provider {
                case .apple: "Apple sign-in didn't finish. Check your connection and try again."
                case .google: "Google sign-in didn't finish. Check your connection and try again."
                }
            }
            inFlight = nil
        }
    }
}

#Preview {
    OnboardingFlow(model: OnboardingModel(stage: .auth, authPath: [.socialAuth]))
}

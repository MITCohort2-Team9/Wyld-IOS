import SwiftUI
import AuthenticationServices

/// Get Started / Create account. Cream background, small logo, adventure
/// illustrations, heading and the three sign-in options.
struct GetStartedView: View {
    let auth: AuthenticationService
    let onAuthenticated: (AuthenticatedUser) -> Void
    let onEmail: () -> Void
    let onSignIn: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme
    @State private var appeared = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                WYLDHeaderLogo()
                    .padding(.top, WYLD.Spacing.s)

                AdventureIllustrationView(appeared: appeared, reduceMotion: reduceMotion)
                    .frame(maxWidth: 360)
                    .frame(maxWidth: .infinity)
                    .padding(.top, WYLD.Spacing.s)

                Text("Your next adventure starts here.")
                    .font(.system(.largeTitle, design: .serif).weight(.semibold))
                    .foregroundStyle(WYLD.Palette.forest)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, WYLD.Spacing.m)
                    .accessibilityAddTraits(.isHeader)

                Text("Create an account to save trails, track your journeys and see what you find.")
                    .font(.subheadline)
                    .foregroundStyle(WYLD.Palette.mutedGrey)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, WYLD.Spacing.xs)

                buttons.padding(.top, WYLD.Spacing.l)

                if case .failed(let message) = auth.status {
                    Label(message, systemImage: "exclamationmark.circle")
                        .font(.footnote)
                        .foregroundStyle(Color(hex: 0xB42318))
                        .padding(.top, WYLD.Spacing.s)
                }

                HStack(spacing: 4) {
                    Text("Already have an account?").foregroundStyle(WYLD.Palette.mutedGrey)
                    Button("Sign in", action: onSignIn)
                        .fontWeight(.semibold)
                        .foregroundStyle(WYLD.Palette.forest)
                        .frame(minHeight: 44)
                }
                .font(.footnote)
                .frame(maxWidth: .infinity)
                .padding(.top, WYLD.Spacing.xs)

                #if DEBUG
                // Development only — lets you test the rest of onboarding before
                // any sign-in provider is configured. Not compiled into release builds.
                Button("Skip sign-in (debug build only)") {
                    onAuthenticated(AuthenticatedUser(id: "debug-user", provider: .email, email: nil, displayName: "Debug"))
                }
                .font(.footnote)
                .foregroundStyle(WYLD.Palette.mutedGrey)
                .frame(maxWidth: .infinity, minHeight: 44)
                #endif
            }
            .padding(.horizontal, WYLD.Spacing.margin)
            .padding(.bottom, WYLD.Spacing.m)
            .opacity(appeared ? 1 : 0)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(WYLD.Palette.cream.ignoresSafeArea())
        .onAppear {
            auth.status = .idle
            withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .easeOut(duration: 0.5)) { appeared = true }
        }
    }

    private var buttons: some View {
        VStack(spacing: WYLD.Spacing.s) {
            // INTEGRATION POINT — requires the "Sign in with Apple" capability.
            SignInWithAppleButton(.continue) { request in
                auth.configure(request)
            } onCompletion: { result in
                Task { if let user = await auth.handleApple(result) { onAuthenticated(user) } }
            }
            .signInWithAppleButtonStyle(colorScheme == .dark ? .white : .black)
            .frame(height: 54)
            .clipShape(RoundedRectangle(cornerRadius: WYLD.Radius.control, style: .continuous))

            // INTEGRATION POINT — requires the GoogleSignIn package + client ID.
            Button {
                Task { if let user = await auth.signInWithGoogle() { onAuthenticated(user) } }
            } label: {
                HStack(spacing: 10) {
                    GoogleLogo()
                    Text("Continue with Google")
                    if auth.status == .working { ProgressView().controlSize(.small) }
                }
            }
            .buttonStyle(WYLDSecondaryButtonStyle())

            Button(action: onEmail) {
                Label("Continue with Email", systemImage: "envelope")
            }
            .buttonStyle(WYLDSecondaryButtonStyle(fill: .clear, stroke: WYLD.Palette.forest))
        }
        .disabled(auth.status == .working)
    }
}

/// Five miniature adventure objects arranged organically. Each is a separate
/// asset so the composition adapts to the screen; SF Symbol placeholders show
/// until the final illustrations are added.
struct AdventureIllustrationView: View {
    let appeared: Bool
    let reduceMotion: Bool

    private struct Item {
        let asset: String, fallback: String, x: CGFloat, y: CGFloat, size: CGFloat, delay: Double
    }
    private let items: [Item] = [
        .init(asset: "auth_backpack", fallback: "backpack.fill", x: 0.28, y: 0.36, size: 0.40, delay: 0.00),
        .init(asset: "auth_signpost", fallback: "signpost.right.and.left.fill", x: 0.76, y: 0.28, size: 0.30, delay: 0.06),
        .init(asset: "auth_binoculars", fallback: "binoculars.fill", x: 0.60, y: 0.62, size: 0.26, delay: 0.12),
        .init(asset: "auth_map", fallback: "map.fill", x: 0.26, y: 0.80, size: 0.34, delay: 0.18),
        .init(asset: "auth_compass", fallback: "safari.fill", x: 0.84, y: 0.74, size: 0.22, delay: 0.24)
    ]

    var body: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(items, id: \.asset) { item in
                    let side = geo.size.width * item.size
                    AssetImage(name: item.asset, fallbackSymbol: item.fallback)
                        .scaledToFit()
                        .frame(width: side, height: side)
                        .clipShape(RoundedRectangle(cornerRadius: UIImage(named: item.asset) == nil ? side * 0.25 : 0,
                                                    style: .continuous))
                        .position(x: geo.size.width * item.x, y: geo.size.height * item.y)
                        .opacity(appeared ? 1 : 0)
                        .offset(y: appeared || reduceMotion ? 0 : 10)
                        .animation(reduceMotion ? .easeOut(duration: 0.2)
                                                : .easeOut(duration: 0.45).delay(item.delay), value: appeared)
                }
            }
        }
        .aspectRatio(1.35, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

/// Google's "G" mark. Add the official asset from Google's branding
/// guidelines as `google_g_logo`. A neutral placeholder shows until then —
/// don't ship without the official asset.
struct GoogleLogo: View {
    var body: some View {
        if UIImage(named: "google_g_logo") != nil {
            Image("google_g_logo").resizable().scaledToFit().frame(width: 18, height: 18)
        } else {
            Circle().strokeBorder(WYLD.Palette.mutedGrey, lineWidth: 1.5).frame(width: 18, height: 18)
        }
    }
}

#Preview {
    GetStartedView(auth: AuthenticationService(), onAuthenticated: { _ in }, onEmail: {}, onSignIn: {})
}

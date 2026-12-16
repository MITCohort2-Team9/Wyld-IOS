import SwiftUI

/// OB/00 → OB/01: full-bleed mountain artwork, then the WYLD logo fades in
/// before the flow moves on to Welcome.
struct SplashView: View {
    @Environment(OnboardingModel.self) private var model
    @State private var showLogo = false

    var body: some View {
        ZStack {
            // "Soft top mist" from Figma OB/01.
            LinearGradient(
                stops: [
                    .init(color: .white.opacity(0.18), location: 0),
                    .init(color: .white.opacity(0), location: 0.4),
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            if showLogo {
                // Figma "Mist glow behind logo": 300×170 ellipse, white 75% → 0 radial fill, 12pt blur.
                EllipticalGradient(colors: [.white.opacity(0.75), .white.opacity(0)])
                    .frame(width: 300, height: 170)
                    .blur(radius: 12)
                    .allowsHitTesting(false)
                    .transition(.opacity)

                WyldLogo(color: Color(red: 0.20, green: 0.30, blue: 0.24), size: 30)
                    .transition(.opacity.combined(with: .scale(scale: 0.9)))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            // Full-bleed artwork; as a background it can't stretch the layout and push the logo off-centre.
            Image("splash_background")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()
        }
        .ignoresSafeArea()
        .contentShape(.rect)
        .onTapGesture {
            // Tap anywhere to skip the splash.
            model.stage = .auth
        }
        .task {
            try? await Task.sleep(for: .seconds(0.8))
            withAnimation(.easeOut(duration: 0.6)) { showLogo = true }
            try? await Task.sleep(for: .seconds(1.6))
            if model.stage == .splash {
                model.stage = .auth
            }
        }
    }
}

#Preview {
    OnboardingFlow(model: OnboardingModel(stage: .splash))
}

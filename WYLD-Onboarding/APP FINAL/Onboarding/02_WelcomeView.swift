import SwiftUI

/// OB/02 / OB/02b: phone mockup previewing the app, with Get Started and Sign In.
/// The two preview variants crossfade every few seconds.
struct WelcomeView: View {
    @Environment(OnboardingModel.self) private var model
    @State private var previewIndex = 0

    private let previews = [
        WelcomePreview(assetName: "welcome_preview_discover", title: "Discover", symbol: "map.fill"),
        WelcomePreview(assetName: "welcome_preview_detail", title: "Visapur Fort", symbol: "mountain.2.fill"),
    ]

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 24)

            PhoneMockup(preview: previews[previewIndex])
                .id(previewIndex)
                .transition(.opacity)
                .frame(maxHeight: 410)

            Spacer(minLength: 24)

            VStack(spacing: 10) {
                Text("Welcome to\nWYLD")
                    .font(WyldType.display(34, relativeTo: .title))
                    .multilineTextAlignment(.center)
                Text("Find trails, waterfalls and wild places around Pune.")
                    .font(NewspaperFont.font(.subheadline))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            VStack(spacing: 12) {
                Button("Get Started") {
                    model.authPath.append(.socialAuth)
                }
                .buttonStyle(.wyld(.primary))

                Button("I already have an account") {
                    model.authPath.append(.signIn)
                }
                .buttonStyle(.wyld(.secondary))
            }
            .padding(.top, 28)
            .padding(.bottom, 16)
        }
        .padding(.horizontal, WyldTheme.horizontalPadding)
        .task {
            // Rotate the preview while this screen is visible.
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(3))
                withAnimation(.easeInOut(duration: 0.5)) {
                    previewIndex = (previewIndex + 1) % previews.count
                }
            }
        }
    }
}

private struct WelcomePreview {
    let assetName: String
    let title: LocalizedStringKey
    let symbol: String
}

/// Device frame from Figma "iPhone mockup (preserve)": 197×410, 5pt bezel,
/// 187×400 screen with 37pt corners, 57×17 Dynamic Island 15pt from the top.
private struct PhoneMockup: View {
    let preview: WelcomePreview

    var body: some View {
        Color.white
            .aspectRatio(187 / 400, contentMode: .fit)
            .overlay {
                AdventureArtwork(
                    assetName: preview.assetName,
                    colors: [WyldTheme.mint, Color(red: 0.42, green: 0.55, blue: 0.45)],
                    symbol: preview.symbol
                )
            }
            .clipShape(.rect(cornerRadius: 37, style: .continuous))
            .overlay(alignment: .top) {
                Capsule()
                    .fill(.black)
                    .frame(width: 57, height: 17)
                    .padding(.top, 10)
            }
            .padding(5)
            .background(Color(red: 0.07, green: 0.07, blue: 0.07), in: .rect(cornerRadius: 42, style: .continuous))
        .shadow(color: .black.opacity(0.15), radius: 20, y: 10)
        .accessibilityHidden(true)
    }
}

#Preview {
    OnboardingFlow(model: OnboardingModel(stage: .auth))
}

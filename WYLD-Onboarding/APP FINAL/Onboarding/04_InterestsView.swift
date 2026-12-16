import SwiftUI

/// OB/04, OB/04a, OB/04b: two-column grid of interests, at least 3 required.
struct InterestsView: View {
    @Environment(OnboardingModel.self) private var model
    private var remaining: Int {
        max(OnboardingModel.minimumInterests - model.selectedInterests.count, 0)
    }

    // Figma OB/04: 166×120 cards, 13pt column gap, 12pt row gap, 24pt side margins.
    private let columns = [GridItem(.flexible(), spacing: 13), GridItem(.flexible(), spacing: 13)]

    var body: some View {
        ScrollView {
            VStack(spacing: 8) {
                WyldLogo(size: 18)
                    .padding(.bottom, 12)
                Text("Choose your interests")
                    .font(WyldType.display(34, relativeTo: .largeTitle))
                Text("Discover places that match what you love. Pick at least \(OnboardingModel.minimumInterests).")
                    .font(AppFont.font(.body))
                    .foregroundStyle(.secondary)
            }
            .multilineTextAlignment(.center)
            .padding(.horizontal, WyldTheme.horizontalPadding)
            .padding(.top, 8)
            .padding(.bottom, 24)

            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(Interest.allCases) { interest in
                    InterestTile(
                        interest: interest,
                        isSelected: model.selectedInterests.contains(interest)
                    ) {
                        withAnimation(.snappy(duration: 0.2)) {
                            model.toggle(interest)
                        }
                    }
                }
            }
            .padding(.horizontal, WyldTheme.horizontalPadding)
        }
        .overlay(alignment: .topLeading) {
            // Back to Welcome (the user can sign in with a different account).
            WyldBackButton {
                model.stage = .auth
            }
            .padding(.leading, 16)
        }
        // The system bottom bar: the cards scroll under it with the iOS edge blur.
        .safeAreaBar(edge: .bottom) {
            Button(remaining == 0 ? "Continue" : "Pick \(remaining) more") {
                model.stage = .location
            }
            .wyldButton(.primary)
            .disabled(remaining > 0)
            .contentTransition(.numericText())
            .animation(.snappy, value: remaining)
            .padding(.horizontal, WyldTheme.horizontalPadding)
            .padding(.bottom, 8)
        }
    }
}

private struct InterestTile: View {
    let interest: Interest
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            // Fixed-height card; the photo fills it and is cropped like Figma's "Fill" image.
            Color(red: 0.86, green: 0.91, blue: 0.87)
                .frame(maxWidth: .infinity)
                .frame(height: 120)
                .overlay {
                    AdventureArtwork(
                        assetName: interest.assetName,
                        colors: interest.placeholderColors,
                        symbol: interest.symbol
                    )
                }
                .overlay {
                    // Figma "Legibility gradient": clear until 35%, then black at 62%.
                    LinearGradient(
                        stops: [
                            .init(color: .black.opacity(0), location: 0.35),
                            .init(color: .black.opacity(0.62), location: 1),
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                }
                .overlay(alignment: .bottomLeading) {
                    Text(interest.title)
                        .font(AppFont.font(.subheadline).weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(8)
                }
                .overlay(alignment: .topTrailing) {
                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(AppFont.font(.title2))
                            .symbolRenderingMode(.palette)
                            .foregroundStyle(.white, WyldTheme.forest)
                            .padding(8)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                .clipShape(.rect(cornerRadius: 20, style: .continuous))
                .contentShape(.rect(cornerRadius: 20, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(WyldTheme.forest, lineWidth: isSelected ? 3 : 0)
                }
                .scaleEffect(isSelected ? 0.96 : 1)
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: isSelected)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#Preview {
    OnboardingFlow(model: OnboardingModel(stage: .interests))
}

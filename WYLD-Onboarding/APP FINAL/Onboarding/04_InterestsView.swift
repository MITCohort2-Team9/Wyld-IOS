import SwiftUI

/// OB/04, OB/04a, OB/04b: two-column grid of interests, at least 3 required.
struct InterestsView: View {
    @Environment(OnboardingModel.self) private var model
    /// Set when Continue is tapped with too few picks, to highlight the hint.
    @State private var showMinimumHint = false
    @State private var nudgeCount = 0

    private var hasEnoughInterests: Bool {
        model.selectedInterests.count >= OnboardingModel.minimumInterests
    }

    // Figma OB/04: 166×120 cards, 13pt column gap, 12pt row gap, 24pt side margins.
    private let columns = [GridItem(.flexible(), spacing: 13), GridItem(.flexible(), spacing: 13)]

    private var statusText: LocalizedStringKey {
        let count = model.selectedInterests.count
        let remaining = OnboardingModel.minimumInterests - count
        if count == 0 {
            return "Tap the places you love · pick at least \(OnboardingModel.minimumInterests)"
        } else if remaining > 0 {
            return "\(count) selected · pick \(remaining) more"
        } else {
            return "\(count) interests selected"
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 6) {
                WyldLogo(size: 18)
                    .padding(.bottom, 8)
                Text("Choose your interests")
                    .font(WyldType.display(26, relativeTo: .title3))
                Text("Discover places that match what you love.")
                    .font(NewspaperFont.font(.footnote))
                    .foregroundStyle(.secondary)
            }
            .multilineTextAlignment(.center)
            .padding(.top, 8)
            .padding(.bottom, 16)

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
            .padding(.leading, 8)
        }
        .onChange(of: model.selectedInterests) { showMinimumHint = false }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 12) {
                Text(statusText)
                    .font(NewspaperFont.font(.caption).weight(showMinimumHint ? .semibold : .regular))
                    .foregroundStyle(showMinimumHint ? WyldTheme.error : .secondary)
                    .contentTransition(.numericText())
                    .keyframeAnimator(initialValue: 0.0, trigger: nudgeCount) { content, offset in
                        content.offset(x: offset)
                    } keyframes: { _ in
                        // Small horizontal shake.
                        KeyframeTrack {
                            for x in [-8.0, 8, -6, 6, 0] {
                                LinearKeyframe(x, duration: 0.06)
                            }
                        }
                    }
                Button("Continue") {
                    if hasEnoughInterests {
                        model.stage = .location
                    } else {
                        withAnimation { showMinimumHint = true }
                        nudgeCount += 1
                    }
                }
                .buttonStyle(.wyld(.primary))
                .sensoryFeedback(.warning, trigger: nudgeCount)
            }
            .padding(.horizontal, WyldTheme.horizontalPadding)
            .padding(.top, 12)
            .padding(.bottom, 8)
            .background(.background)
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
                        .font(NewspaperFont.font(.caption).weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(8)
                }
                .overlay(alignment: .topTrailing) {
                    if isSelected {
                        Image(systemName: "checkmark")
                            .font(NewspaperFont.font(.caption2).bold())
                            .foregroundStyle(.white)
                            .frame(width: 24, height: 24)
                            .background(WyldTheme.forest, in: .circle)
                            .overlay(Circle().strokeBorder(.white, lineWidth: 1.5))
                            .padding(10)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                .clipShape(.rect(cornerRadius: 16, style: .continuous))
                .contentShape(.rect(cornerRadius: 16, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(WyldTheme.forest, lineWidth: isSelected ? 2.5 : 0)
                }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#Preview {
    OnboardingFlow(model: OnboardingModel(stage: .interests))
}

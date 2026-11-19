import SwiftUI

/// Choose interests — two pages of six tiles. Selections live in the shared
/// `UserPreferences`, so they persist across both pages and Back navigation.
/// Page 1 can always move on; page 2 needs at least 3 selections in total.
///
/// Header step: interests are setup step 1 of 2 and location is step 2 of 2,
/// so both interest pages show "1 OF 2"; the page itself is shown below the grid.
struct InterestsView: View {
    let page: Int            // 1 or 2
    let onBack: () -> Void
    let onNext: () -> Void

    @Environment(UserPreferences.self) private var preferences

    private var isLastPage: Bool { page == 2 }
    private var count: Int { preferences.selectedInterests.count }
    private var canContinue: Bool { !isLastPage || preferences.canFinishInterests }

    var body: some View {
        VStack(spacing: 0) {
            OnboardingHeader(step: 1, totalSteps: 2, onBack: onBack)
                .padding(.top, WYLD.Spacing.xs)

            ScrollView {
                VStack(alignment: .leading, spacing: WYLD.Spacing.s) {
                    Text("What pulls you outdoors?")
                        .font(.largeTitle.weight(.bold))
                        .foregroundStyle(WYLD.Palette.charcoal)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                    HeadingAccent(color: WYLD.Palette.forest)
                    Text("Pick a few. We’ll use them to discover your kind of adventures — you can change this anytime.")
                        .font(.subheadline)
                        .foregroundStyle(WYLD.Palette.mutedGrey)
                        .fixedSize(horizontal: false, vertical: true)

                    InterestGrid(categories: InterestCategory.page(page))
                        .padding(.top, WYLD.Spacing.m)
                }
                .padding(.horizontal, WYLD.Spacing.margin - 4)
                .padding(.top, WYLD.Spacing.l)
                .padding(.bottom, WYLD.Spacing.m)
            }
            .scrollIndicators(.hidden)
        }
        .background(WYLD.Palette.cream.ignoresSafeArea())
        .safeAreaInset(edge: .bottom) { footer }
    }

    private var footer: some View {
        VStack(spacing: WYLD.Spacing.xs) {
            HStack {
                Text(selectionText)
                    .contentTransition(.numericText())
                    .animation(WYLD.Motion.standard, value: count)
                Spacer()
                PageDots(current: page, total: 2)
            }
            .font(.footnote)
            .foregroundStyle(WYLD.Palette.mutedGrey)

            Button(isLastPage ? "Continue" : "Next", action: onNext)
                .buttonStyle(WYLDPrimaryButtonStyle())
                .disabled(!canContinue)
                .animation(WYLD.Motion.standard, value: canContinue)
                .accessibilityHint(canContinue ? "" : "Select at least \(InterestCategory.minimumSelection) interests to continue")
        }
        .padding(.horizontal, WYLD.Spacing.margin)
        .padding(.top, WYLD.Spacing.s)
        .padding(.bottom, WYLD.Spacing.xs)
        .background(WYLD.Palette.cream.opacity(0.97).ignoresSafeArea())
    }

    private var selectionText: String {
        let minimum = InterestCategory.minimumSelection
        if count >= minimum { return "\(count) selected" }
        return "\(count) selected · pick at least \(minimum)"
    }
}

/// Small "page n of 2" dots for the two interest pages.
private struct PageDots: View {
    let current: Int
    let total: Int
    var body: some View {
        HStack(spacing: 6) {
            ForEach(1...total, id: \.self) { i in
                Capsule()
                    .fill(i == current ? WYLD.Palette.forest : WYLD.Palette.charcoal.opacity(0.15))
                    .frame(width: i == current ? 16 : 6, height: 6)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Page \(current) of \(total)")
    }
}

#Preview {
    InterestsView(page: 1, onBack: {}, onNext: {}).environment(UserPreferences())
}

import SwiftUI

// All achievements (Profile › Achievements › View All): earned first, then what's left and how close you are.
struct AchievementsView: View {
    let achievements: [Achievement]
    @Environment(\.dismiss) private var dismiss

    private var earned: [Achievement] { achievements.filter(\.isEarned) }
    private var locked: [Achievement] { achievements.filter { !$0.isEarned } }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                HStack(spacing: 12) {
                    PhotoGlassButton(systemImage: WYLDIcon.back.sfSymbol, tint: ProfileStyle.text) { dismiss() }
                        .accessibilityLabel("Back")
                    Text("Achievements")
                        .font(WyldType.display(28, relativeTo: .title))
                        .foregroundStyle(ProfileStyle.text)
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    Text("\(earned.count) / \(achievements.count)")
                        .font(NewspaperFont.system(size: 15, weight: .semibold))
                        .foregroundStyle(ProfileStyle.accent)
                }
                section("Earned", earned)
                section("To unlock", locked)
            }
            .padding(.horizontal, 16)
            .padding(.top, 4)
            .padding(.bottom, 32)
        }
        .scrollIndicators(.hidden)
        .background { OnboardingArtworkBackground() }
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .swipeBackEnabled()
    }

    @ViewBuilder
    private func section(_ title: String, _ items: [Achievement]) -> some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text(title.uppercased())
                    .font(NewspaperFont.system(size: 12, weight: .semibold))
                    .tracking(1.2)
                    .foregroundStyle(ProfileStyle.muted)
                VStack(spacing: 0) {
                    ForEach(Array(items.enumerated()), id: \.element.id) { i, item in
                        row(item)
                        if i < items.count - 1 {
                            Rectangle().fill(ProfileStyle.cardStroke).frame(height: 1).padding(.leading, 84)
                        }
                    }
                }
                .background(ProfileStyle.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(ProfileStyle.cardStroke, lineWidth: 1))
            }
        }
    }

    private func row(_ a: Achievement) -> some View {
        HStack(spacing: 14) {
            AchievementBadge(achievement: a, size: 54)
            VStack(alignment: .leading, spacing: 3) {
                Text(a.title)
                    .font(NewspaperFont.system(size: 16, weight: .semibold))
                    .foregroundStyle(ProfileStyle.text)
                Text(a.detail)
                    .font(NewspaperFont.system(size: 13))
                    .foregroundStyle(ProfileStyle.muted)
            }
            Spacer(minLength: 8)
            if let progress = a.progress {
                Text(progress)
                    .font(NewspaperFont.system(size: 13, weight: .semibold))
                    .foregroundStyle(ProfileStyle.muted)
            } else {
                Image(systemName: "checkmark.seal.fill")
                    .font(NewspaperFont.system(size: 20))
                    .foregroundStyle(ProfileStyle.green)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .accessibilityElement(children: .combine)
    }
}

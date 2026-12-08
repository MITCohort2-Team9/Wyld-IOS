import SwiftUI

// Heart that bounces when toggled. Used on the card, the detail hero and the detail bottom bar.
struct SaveHeartButton: View {
    let isSaved: Bool
    var size: CGFloat = 40
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: isSaved ? "heart.fill" : "heart")
                .font(NewspaperFont.system(size: 17, weight: .semibold))
                .foregroundStyle(isSaved ? Color.wyld.difficultyHard : Color.wyld.textPrimary)
                .symbolEffect(.bounce, value: isSaved)
                .contentTransition(.symbolEffect(.replace))
                .frame(width: size, height: size)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .circle)
        .sensoryFeedback(.impact(weight: .light), trigger: isSaved)
        .accessibilityLabel(isSaved ? "Saved" : "Save")
    }
}

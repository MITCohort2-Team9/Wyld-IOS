import SwiftUI

// Heart that bounces when toggled. Used on the card, the detail hero and the detail bottom bar.
// The bounce and haptic are keyed to this button's own taps, so saving one card never animates
// another card's heart (the deck keeps several cards on screen at once).
struct SaveHeartButton: View {
    let isSaved: Bool
    var size: CGFloat = 40
    let action: () -> Void

    // Counts taps on this button only.
    @State private var taps = 0

    var body: some View {
        Button {
            taps += 1
            action()
        } label: {
            Image(systemName: isSaved ? "heart.fill" : "heart")
                .font(NewspaperFont.system(size: 17, weight: .semibold))
                .foregroundStyle(isSaved ? Color.wyld.difficultyHard : Color.wyld.textPrimary)
                .symbolEffect(.bounce, value: taps)
                .contentTransition(.symbolEffect(.replace))
                .frame(width: size, height: size)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .circle)
        .sensoryFeedback(.impact(weight: .light), trigger: taps)
        .accessibilityLabel(isSaved ? "Saved" : "Save")
    }
}

// The heart drawn on cards peeking behind the front card: same look, but no button,
// no glass interaction and no animation, so it stays still while the front card is used.
struct StaticHeartBadge: View {
    let isSaved: Bool
    var size: CGFloat = 40

    var body: some View {
        Image(systemName: isSaved ? "heart.fill" : "heart")
            .font(NewspaperFont.system(size: 17, weight: .semibold))
            .foregroundStyle(isSaved ? Color.wyld.difficultyHard : Color.wyld.textPrimary)
            .frame(width: size, height: size)
            .background(.ultraThinMaterial, in: Circle())
            .transaction { $0.animation = nil }
            .accessibilityHidden(true)
    }
}

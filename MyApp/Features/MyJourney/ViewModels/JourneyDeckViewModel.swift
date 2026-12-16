import SwiftUI
import Observation

// State and motion for a My Journey card stack: swipe the front card to the back, tap to flip
@Observable
final class JourneyDeckViewModel {
    var cards: [DeckCard] = []
    // Card at the front of the stack
    var frontIndex = 0
    // Horizontal drag of the front card
    var dragX: CGFloat = 0
    // 0 = front face, 180 = back face (front card only)
    var flipAngle: Double = 0
    var isFlipped = false
    // Haptic trigger
    var flipCount = 0

    // Each card behind the front one peeks this far above it and is this much smaller
    static let peekStep: CGFloat = 14
    static let scaleStep: CGFloat = 0.05
    // Cards shown behind the front card (ticket deck)
    static let behindShown = 2

    // Pass decks (Scheduled, Saved) spread over the whole area: ≈200 pt of the front card shows above the
    // bottom (never more than 40% of the area, so the back strips stay ≥ 28 pt on iPhone SE), and the
    // deepest card (d = 6, or the last card in a shorter deck) sits 16 pt below the top, gaps shrinking by r.
    static let spreadFrontShown: CGFloat = 200
    static let spreadFrontShare: CGFloat = 0.40
    static let spreadTopInset: CGFloat = 16
    static let spreadRatio: CGFloat = 0.86
    static let spreadScale: CGFloat = 0.92
    static let spreadBehind = 6
    // Height of the fade over the bottom of a pass deck
    static let fade: CGFloat = 96

    // Every deck (Scheduled, Saved, Completed) is the same centred stack: the front card in the middle
    // with two cards peeking above it. The spread layout below is kept but no longer used.
    var spreads: Bool { false }
    // Cards drawn behind the front one
    var shownBehind: Int { spreads ? Self.spreadBehind : Self.behindShown }

    static let swipeSpring = Animation.spring(response: 0.42, dampingFraction: 0.86)
    static let flipSpring = Animation.spring(response: 0.40, dampingFraction: 0.82)

    var frontCard: DeckCard? { cards.indices.contains(frontIndex) ? cards[frontIndex] : nil }

    // Replaces the cards, keeping the same card at the front when it's still there
    func update(cards new: [DeckCard]) {
        let frontID = frontCard?.id
        cards = new
        frontIndex = frontID.flatMap { id in new.firstIndex { $0.id == id } } ?? 0
    }

    // Position of a card in the stack: 0 = front, then 1, 2… behind it (wrapping round)
    func depth(of index: Int) -> Int {
        guard !cards.isEmpty else { return 0 }
        return (index - frontIndex + cards.count) % cards.count
    }

    // Front card follows the finger; with one card it only gives a little
    func dragChanged(_ translation: CGFloat) {
        dragX = cards.count > 1 ? translation : translation * 0.25
    }

    // Past the threshold the front card goes to the back; otherwise it springs home
    func dragEnded(predicted: CGFloat, width: CGFloat, reduceMotion: Bool) {
        if cards.count > 1 && abs(predicted) > width * 0.35 {
            move(by: 1, reduceMotion: reduceMotion)
        } else {
            withAnimation(Self.swipeSpring) { dragX = 0 }
        }
    }

    // Brings the card `step` places away to the front (1 = next, -1 = previous)
    func move(by step: Int, reduceMotion: Bool) {
        guard cards.count > 1 else { return }
        withAnimation(reduceMotion ? .easeOut(duration: 0.2) : Self.swipeSpring) {
            frontIndex = (frontIndex + step % cards.count + cards.count) % cards.count
            dragX = 0
            flipAngle = 0
            isFlipped = false
        }
    }

    // Brings one card to the front
    func bringToFront(_ index: Int, reduceMotion: Bool) {
        guard cards.indices.contains(index), index != frontIndex else { return }
        move(by: index - frontIndex, reduceMotion: reduceMotion)
    }

    // Flip the front ticket; a tap mid-flip retargets from where it is
    func flip(reduceMotion: Bool) {
        guard frontCard?.hasBack == true else { return }
        isFlipped.toggle()
        flipCount += 1
        withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : Self.flipSpring) {
            flipAngle = isFlipped ? 180 : 0
        }
    }

    // Card width that fits the area, leaving room for the cards peeking above
    static func cardWidth(aspect: CGFloat, in size: CGSize) -> CGFloat {
        let maxHeight = size.height - peekStep * CGFloat(behindShown) * 2 - 24
        return max(0, min(size.width - 48, maxHeight / aspect))
    }

    // Pose of one card: passes spread over the area, tickets stack centred in it
    func pose(for index: Int, in size: CGSize, reduceMotion: Bool) -> CardPose {
        spreads ? spreadPose(for: index, in: size, reduceMotion: reduceMotion)
                : stackPose(for: index, in: size, reduceMotion: reduceMotion)
    }

    // Top of a card at (fractional) depth d in a pass deck of `count` cards: G·(1 − rᵈ)/(1 − r) above the front card.
    // G fits the deepest card to the top; a short deck caps G at 80% of a card so it still overlaps like a deck.
    static func spreadTop(depth d: CGFloat, count: Int, in size: CGSize) -> CGFloat {
        let frontTop = size.height - min(spreadFrontShown, size.height * spreadFrontShare)
        let r = spreadRatio
        let deepest = CGFloat(min(max(count - 1, 1), spreadBehind))
        let fitted = (frontTop - spreadTopInset) * (1 - r) / (1 - pow(r, deepest))
        let cardHeight = (size.width - 24) * TrekTicketView.canvas.height / TrekTicketView.canvas.width
        let gap = min(fitted, cardHeight * 0.8)
        return frontTop - gap * (1 - pow(r, d)) / (1 - r)
    }

    // Pass deck: front card low in the area, the cards behind climbing to the top and narrowing by 0.92ᵈ
    private func spreadPose(for index: Int, in size: CGSize, reduceMotion: Bool) -> CardPose {
        let d = depth(of: index)
        var pose = CardPose()
        pose.zIndex = -Double(d)
        if d == 0 {
            pose.y = Self.spreadTop(depth: 0, count: cards.count, in: size)
            pose.x = dragX
            pose.rotation = reduceMotion ? 0 : Double(dragX / max(size.width, 1)) * 12
            return pose
        }
        // Cards behind move up one place as the front card is dragged away
        let progress = min(abs(dragX) / max(size.width * 0.5, 1), 1)
        let depth = max(CGFloat(d) - progress, 0)
        let shown = min(depth, CGFloat(Self.spreadBehind))
        pose.y = Self.spreadTop(depth: shown, count: cards.count, in: size)
        pose.scale = reduceMotion ? 1 : pow(Self.spreadScale, shown)
        pose.opacity = Double(min(max(CGFloat(Self.spreadBehind) + 1 - depth, 0), 1))
        return pose
    }

    // Ticket deck: the front card plus two peeks, centred in the area
    private func stackPose(for index: Int, in size: CGSize, reduceMotion: Bool) -> CardPose {
        let d = depth(of: index)
        let aspect = cards[index].aspect
        let height = Self.cardWidth(aspect: aspect, in: size) * aspect
        let rise = Self.peekStep * CGFloat(min(cards.count - 1, Self.behindShown))
        let frontTop = (size.height - height + rise) / 2

        var pose = CardPose()
        pose.zIndex = -Double(d)
        if d == 0 {
            pose.y = frontTop
            pose.x = dragX
            pose.rotation = reduceMotion ? 0 : Double(dragX / max(size.width, 1)) * 12
            return pose
        }
        // Cards behind move up one place as the front card is dragged away
        let progress = min(abs(dragX) / max(size.width * 0.5, 1), 1)
        let depth = max(CGFloat(d) - progress, 0)
        let shown = min(depth, CGFloat(Self.behindShown))
        pose.y = frontTop - Self.peekStep * shown
        pose.scale = reduceMotion ? 1 : 1 - Self.scaleStep * shown
        pose.opacity = Double(min(max(CGFloat(Self.behindShown) + 1 - depth, 0), 1))
        return pose
    }
}

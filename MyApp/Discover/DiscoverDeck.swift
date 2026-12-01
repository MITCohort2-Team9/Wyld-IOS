import SwiftUI

/// Peek deck from the Figma Discover screens and the screen recording.
///
/// - The front card follows the finger 1:1 and tilts slightly.
/// - Swipe left → next destination, swipe right → previous (symmetric, loops).
/// - The previous card peeks on the left, the next two on the right; peeking cards are shorter and dimmed.
/// - On release the outgoing card settles into the opposite peek on a spring and the incoming card grows into place.
/// - Commit uses distance OR the projected end of the flick, so a quick flick is enough.
/// - Tapping a peeking card brings it to the front. Tapping the front card is handled by the card
///   (edges change photo, centre opens the trail page).
struct DiscoverDeck: View {
    let treks: [Trek]
    @Binding var index: Int
    let zoomNamespace: Namespace.ID
    let onOpen: (Trek) -> Void

    @State private var dragX: CGFloat = 0
    @State private var isDragging = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let sideInset: CGFloat = 36       // front card margin (Figma: x = 36 on a 393 pt screen)
    private let peekStep: CGFloat = 22        // how far each peeking card sticks out
    private let heightStep: CGFloat = 0.06    // each step back is 6 % shorter (540 → 508 → 476)

    var body: some View {
        GeometryReader { geo in
            let cardWidth = geo.size.width - sideInset * 2
            let cardHeight = geo.size.height
            let progress = max(-1, min(1, dragX / cardWidth))

            ZStack {
                ForEach(Array(treks.enumerated()), id: \.element.id) { i, trek in
                    let rel = relativePosition(of: i)
                    if rel >= -1 && rel <= 2 {
                        let isFront = rel == 0
                        let slot = CGFloat(rel) + (isFront ? 0 : progress)
                        let depth = min(abs(slot), 2)

                        DiscoverCardView(
                            trek: trek,
                            isFront: isFront,
                            isPaused: isDragging,
                            onOpen: {
                                if isFront { onOpen(trek) } else { step(rel > 0 ? 1 : -1) }
                            }
                        )
                        .matchedTransitionSource(id: trek.id, in: zoomNamespace) { source in
                            source.clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                        }
                        .frame(width: cardWidth, height: cardHeight * (1 - heightStep * (isFront ? 0 : depth)))
                        .overlay {
                            RoundedRectangle(cornerRadius: 28, style: .continuous)
                                .fill(.black.opacity(isFront ? 0 : 0.18 * min(depth, 1.5)))
                                .allowsHitTesting(false)
                        }
                        .rotationEffect(.degrees(isFront && !reduceMotion ? Double(progress) * 7 : 0), anchor: .bottom)
                        .offset(x: isFront ? dragX : offsetX(for: slot))
                        .zIndex(isFront ? 10 : 5 - Double(abs(slot)))
                        .allowsHitTesting(isFront || abs(rel) == 1)
                        .accessibilityHidden(!isFront)
                    }
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .contentShape(Rectangle())
            .simultaneousGesture(dragGesture(cardWidth: cardWidth))
            .accessibilityElement(children: .contain)
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: step(1)
                case .decrement: step(-1)
                @unknown default: break
                }
            }
        }
        .sensoryFeedback(.selection, trigger: index)
    }

    /// Position of card `i` relative to the front card: -1 (left peek), 0 (front), 1, 2 (right peeks).
    private func relativePosition(of i: Int) -> Int {
        let n = treks.count
        guard n > 0 else { return 0 }
        var r = (i - index + n) % n
        if r > n - 2 { r -= n }          // last card wraps to the left peek
        return r
    }

    /// Horizontal offset for a (possibly fractional) slot: ±22 pt per step, then 20 pt for the third card.
    private func offsetX(for slot: CGFloat) -> CGFloat {
        let s = abs(slot)
        let magnitude = s <= 1 ? s * peekStep : peekStep + (s - 1) * 20
        return slot < 0 ? -magnitude : magnitude
    }

    private func dragGesture(cardWidth: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 12)
            .onChanged { value in
                // Only take over when the movement is mostly horizontal.
                guard abs(value.translation.width) > abs(value.translation.height) || isDragging else { return }
                isDragging = true
                dragX = value.translation.width
            }
            .onEnded { value in
                guard isDragging else { return }
                isDragging = false
                let projected = value.predictedEndTranslation.width
                let threshold = cardWidth * 0.32
                if dragX < -threshold || projected < -cardWidth * 0.6 {
                    step(1)
                } else if dragX > threshold || projected > cardWidth * 0.6 {
                    step(-1)
                } else {
                    withAnimation(.spring(duration: 0.4, bounce: 0.25)) { dragX = 0 }
                }
            }
    }

    private func step(_ delta: Int) {
        let n = treks.count
        let animation: Animation = reduceMotion ? .easeInOut(duration: 0.25) : .spring(duration: 0.5, bounce: 0.18)
        withAnimation(animation) {
            index = (index + delta + n) % n
            dragX = 0
        }
    }
}

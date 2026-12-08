import SwiftUI

// The card deck on the Discover tab. Swipe left for the next trek, right for the previous one (it loops).
// The previous card peeks on the left and the next two on the right; tap a peeking card to bring it forward.
struct DiscoverDeck: View {
    let model: DiscoverViewModel
    let zoomNamespace: Namespace.ID
    let onOpen: (Trek, _ photoIndex: Int) -> Void

    // How far the front card has been dragged. Kept here because it drives the animation.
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
                ForEach(Array(model.treks.enumerated()), id: \.element.id) { i, trek in
                    let rel = model.relativePosition(of: i)
                    if rel >= -1 && rel <= 2 {
                        let isFront = rel == 0
                        let slot = CGFloat(rel) + (isFront ? 0 : progress)
                        let depth = min(abs(slot), 2)

                        DiscoverCardView(
                            trek: trek,
                            isFront: isFront,
                            isPaused: isDragging,
                            onOpen: { photo in
                                if isFront { onOpen(trek, photo) } else { step(rel > 0 ? 1 : -1) }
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
        .sensoryFeedback(.selection, trigger: model.index)
    }

    // Horizontal offset for a (possibly fractional) slot: ±22 pt per step, then 20 pt for the third card.
    private func offsetX(for slot: CGFloat) -> CGFloat {
        let s = abs(slot)
        let magnitude = s <= 1 ? s * peekStep : peekStep + (s - 1) * 20
        return slot < 0 ? -magnitude : magnitude
    }

    // The card follows the finger; on release a long drag or a quick flick changes card, otherwise it springs back.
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

    // Brings the next (+1) or previous (-1) card to the front.
    private func step(_ delta: Int) {
        let animation: Animation = reduceMotion ? .easeInOut(duration: 0.25) : .spring(duration: 0.5, bounce: 0.18)
        withAnimation(animation) {
            model.move(by: delta)
            dragX = 0
        }
    }
}

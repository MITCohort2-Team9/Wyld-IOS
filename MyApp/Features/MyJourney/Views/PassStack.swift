import SwiftUI

// Peek stack of passes: newest at the front, tap a back card to bring it forward,
// drag up/down to browse, tap the front card to open it.
struct PassStack<Card: Identifiable, Face: View>: View where Card.ID: Hashable {
    let cards: [Card]                     // oldest first
    let slots: (Int) -> [StackSlot]
    let caption: (Card) -> String
    let face: (Card, _ isFront: Bool) -> Face
    // Called when a different card comes to the front.
    var onFront: ((Card) -> Void)? = nil
    let onOpen: (Card) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var order: [Card.ID] = []

    // Saved display order (front = last), with new cards added at the front.
    private var displayOrder: [Card.ID] {
        let ids = cards.map(\.id)
        var kept = order.filter(ids.contains)
        kept += ids.filter { !kept.contains($0) }
        return kept
    }

    private var visible: [Card] {
        let lookup = Dictionary(uniqueKeysWithValues: cards.map { ($0.id, $0) })
        return displayOrder.suffix(3).compactMap { lookup[$0] }
    }

    private var bring: Animation { reduceMotion ? .easeOut(duration: 0.25) : .spring(duration: 0.45, bounce: 0.15) }

    var body: some View {
        let shown = visible
        let positions = slots(shown.count)
        ZStack(alignment: .top) {
            ForEach(Array(shown.enumerated()), id: \.element.id) { i, card in
                let slot = positions[min(i, positions.count - 1)]
                let isFront = i == shown.count - 1
                face(card, isFront)
                    .frame(width: slot.width, height: slot.height)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .shadow(color: .black.opacity(0.45), radius: 18, y: 8)
                    .padding(.top, slot.y)
                    .zIndex(Double(i))
                    .onTapGesture { isFront ? onOpen(card) : bringToFront(card.id) }
                    .accessibilityElement(children: .contain)
                    .accessibilityAddTraits(.isButton)
                    .accessibilityHint(isFront ? "Opens this pass" : "Brings this pass to the front")
            }

            if let front = shown.last, let slot = positions.last {
                Text(caption(front))
                    .font(NewspaperFont.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.wyld.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, (393 - slot.width) / 2)
                    .padding(.top, slot.y + slot.height + 16)
                    .id(front.id)
                    .transition(.opacity)
            }
        }
        .frame(width: 393)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 20).onEnded { value in
                guard abs(value.translation.height) > 40, shown.count > 1 else { return }
                withAnimation(bring) {
                    var ids = displayOrder
                    if value.translation.height > 0 {
                        ids.insert(ids.removeLast(), at: 0)        // front goes to the back
                    } else {
                        ids.append(ids.removeFirst())              // backmost comes forward
                    }
                    order = ids
                }
            }
        )
        .sensoryFeedback(.selection, trigger: shown.last?.id)
        .onChange(of: shown.last?.id, initial: true) { if let front = shown.last { onFront?(front) } }
        .onAppear { order = displayOrder }
        .onChange(of: cards.map(\.id)) { order = displayOrder }
    }

    // Moves a card to the front of the stack.
    private func bringToFront(_ id: Card.ID) {
        withAnimation(bring) {
            var ids = displayOrder
            ids.removeAll { $0 == id }
            ids.append(id)
            order = ids
        }
    }
}

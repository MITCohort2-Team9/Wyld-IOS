import SwiftUI

// Five tall tickets, newest at the bottom/front, older ones peeking above. Scrolls vertically.
struct CompletedStack: View {
    let tickets: [CompletedTrek]   // oldest first
    let lifted: CompletedTrek?
    let namespace: Namespace.ID
    // Ticket that plays the drop-in when it is added (FILE TO MY JOURNEY).
    var droppingID: String? = nil
    let onTap: (CompletedTrek) -> Void

    var body: some View {
        // The five newest fill the five slots; when one is added the others shift back one slot.
        let shown = Array(tickets.suffix(5))
        let n = shown.count
        ScrollView {
            ZStack(alignment: .top) {
                ForEach(Array(shown.enumerated()), id: \.element.id) { i, ticket in
                    let depth = CGFloat(n - 1 - i)
                    let w = 300 - 9 * depth, h = 600 - 18 * depth
                    let y = 74 * CGFloat(i)
                    Group {
                        if lifted?.id == ticket.id {
                            Color.clear.frame(width: w, height: h)
                        } else {
                            CompletedTicketImage(ticket: ticket)
                                .overlay(Color.black.opacity(0.07 * depth).clipShape(RoundedRectangle(cornerRadius: 10)))
                                .frame(width: w, height: h)
                                .matchedGeometryEffect(id: ticket.id, in: namespace)
                                .shadow(color: .black.opacity(0.45), radius: 18, y: 8)
                                .rarityGlow(ticket.rarity, strength: 0.6)
                                .onTapGesture { onTap(ticket) }
                                .accessibilityAddTraits(.isButton)
                                .accessibilityHint("Lifts the ticket")
                        }
                    }
                    .padding(.top, y)
                    .zIndex(Double(i))
                    .transition(ticket.id == droppingID ? .ticketDropIn : .opacity)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 8)
            .padding(.bottom, 150)
        }
        .scrollIndicators(.hidden)
        .opacity(lifted == nil ? 1 : 0.28)
    }
}

// ST/01: a newly filed ticket drops onto the front of the stack (y −500 → 0, rotation −6° → 0).
private struct DropInModifier: ViewModifier {
    let active: Bool
    func body(content: Content) -> some View {
        content
            .offset(y: active ? -500 : 0)
            .rotationEffect(.degrees(active ? -6 : 0))
    }
}

// How a newly filed ticket drops onto the stack.
extension AnyTransition {
    static var ticketDropIn: AnyTransition {
        .asymmetric(insertion: .modifier(active: DropInModifier(active: true), identity: DropInModifier(active: false)),
                    removal: .opacity)
    }
}

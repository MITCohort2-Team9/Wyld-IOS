import SwiftUI

// Completed tickets in a grid. Tap one to lift it.
struct TicketGrid: View {
    let tickets: [CompletedTrek]   // newest first
    let lifted: CompletedTrek?
    let namespace: Namespace.ID
    let onTap: (CompletedTrek) -> Void

    var body: some View {
        ScrollView {
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(111), spacing: 10), count: 3), spacing: 10) {
                ForEach(tickets) { ticket in
                    VStack(spacing: 6) {
                        if lifted?.id == ticket.id {
                            Color.clear.frame(width: 111, height: 247)
                        } else {
                            CompletedTicketImage(ticket: ticket, cornerRadius: 4)
                                .frame(width: 111, height: 247)
                                .matchedGeometryEffect(id: ticket.id, in: namespace)
                                .rarityGlow(ticket.rarity, strength: 0.5)
                                .onTapGesture { onTap(ticket) }
                                .accessibilityLabel("\(ticket.name) ticket")
                                .accessibilityAddTraits(.isButton)
                        }
                        Text(ticket.name)
                            .font(NewspaperFont.system(size: 11, weight: .semibold))
                            .foregroundStyle(JourneyStyle.text.opacity(0.8))
                            .lineLimit(1)
                    }
                }
            }
            .padding(.top, 20)
            .padding(.bottom, 120)
        }
        .scrollIndicators(.hidden)
        .opacity(lifted == nil ? 1 : 0.28)
    }
}

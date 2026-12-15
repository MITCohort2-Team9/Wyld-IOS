import SwiftUI

// Completed tickets in a grid. Tap one to open it in the deck.
struct TicketGrid: View {
    let tickets: [TrekTicket]   // newest first
    let onTap: (TrekTicket) -> Void

    // Tile width; the ticket canvas scales to it
    private let tileWidth: CGFloat = 111

    var body: some View {
        ScrollView {
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(tileWidth), spacing: 10), count: 3), spacing: 10) {
                ForEach(tickets) { ticket in
                    VStack(spacing: 6) {
                        TicketCanvas(scale: tileWidth / CompletedTicketView.size.width) {
                            CompletedTicketView(ticket: ticket, isFlipped: false)
                        }
                        .shadow(color: .black.opacity(0.18), radius: 8, y: 4)
                        .onTapGesture { onTap(ticket) }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("\(ticket.trekName) ticket")
                        .accessibilityAddTraits(.isButton)
                        Text(ticket.trekName)
                            .font(NewspaperFont.system(size: 11, weight: .semibold))
                            .foregroundStyle(Color.wyld.textSecondary)
                            .lineLimit(1)
                    }
                }
            }
            .padding(.top, 20)
            .padding(.bottom, 120)
        }
        .scrollIndicators(.hidden)
    }
}

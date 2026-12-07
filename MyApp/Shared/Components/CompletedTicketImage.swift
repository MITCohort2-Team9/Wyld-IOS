import SwiftUI

// The front of a completed ticket. Partial treks get a plain dashed stub instead of the art.
struct CompletedTicketImage: View {
    let ticket: CompletedTrek
    var cornerRadius: CGFloat = 10

    var body: some View {
        if ticket.isPartial {
            // Partial treks don't earn an Adventure Card: a plain stub instead of the art.
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(Color(hex: 0x2A2520))
                .overlay(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(style: StrokeStyle(lineWidth: 1.5, dash: [6, 5])).foregroundStyle(JourneyStyle.text.opacity(0.35)))
                .overlay(alignment: .top) {
                    VStack(spacing: 6) {
                        Text("PARTIAL TREK").font(.martian(11, semibold: true)).foregroundStyle(JourneyStyle.text.opacity(0.7))
                        Text(ticket.name.uppercased()).font(WyldType.display(24, relativeTo: .title)).foregroundStyle(JourneyStyle.text)
                            .multilineTextAlignment(.center).minimumScaleFactor(0.6)
                        Text(ticket.date).font(.martian(11)).foregroundStyle(JourneyStyle.text.opacity(0.6))
                    }
                    .padding(.horizontal, 12)
                    .padding(.top, 20)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(ticket.name), partial trek")
        } else if let record = ticket.record {
            // Recorded trek: the live Adventure Card with the trek's own numbers.
            RecordTicketFront(record: record)
        } else {
            Image(ticket.ticketImage)
                .resizable()
                .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                .accessibilityLabel("\(ticket.name) ticket, \(ticket.rarity.rawValue)")
        }
    }
}

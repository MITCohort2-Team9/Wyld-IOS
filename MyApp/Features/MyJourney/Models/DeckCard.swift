import SwiftUI

// One card in a My Journey deck: a scheduled pass, a saved pass or a completed ticket
enum DeckCard: Identifiable {
    case scheduled(TrekPlan)
    case saved(SavedTrek)
    case ticket(TrekTicket)

    var id: String {
        switch self {
        case .scheduled(let p): p.id.uuidString
        case .saved(let s): s.id
        case .ticket(let t): t.id
        }
    }

    // Only completed tickets have a back to flip to
    var hasBack: Bool {
        if case .ticket = self { true } else { false }
    }

    // Height ÷ width of the card artwork
    var aspect: CGFloat {
        switch self {
        case .ticket: CompletedTicketView.size.height / CompletedTicketView.size.width
        case .scheduled, .saved: TrekTicketView.canvas.height / TrekTicketView.canvas.width
        }
    }
}

// Where one card sits and how it's turned; the deck applies it with transforms and opacity only
struct CardPose: Equatable {
    var x: CGFloat = 0            // horizontal offset from the centre
    var y: CGFloat = 0            // top of the card in the deck area
    var scale: CGFloat = 1        // anchored at the top edge
    var rotation: Double = 0      // tilt while dragging, in degrees
    var opacity: Double = 1
    var zIndex: Double = 0
}

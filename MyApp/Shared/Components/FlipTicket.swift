import SwiftUI

// A ticket that flips over to show its back. Used on My Journey and the Adventure Card.
// The face swaps halfway through the turn.
struct FlipTicket: View {
    let ticket: CompletedTrek
    let turned: Bool
    let reduceMotion: Bool

    var body: some View {
        let angle: Double = reduceMotion ? 0 : (turned ? 180 : 0)
        ZStack {
            CompletedTicketImage(ticket: ticket)
                .modifier(FaceVisibility(angle: angle, isFront: true, crossfadeTurned: reduceMotion ? turned : nil))
            if let record = ticket.record {
                RecordTicketBack(record: record)
                    .scaleEffect(x: reduceMotion ? 1 : -1)
                    .modifier(FaceVisibility(angle: angle, isFront: false, crossfadeTurned: reduceMotion ? turned : nil))
            } else if let back = ticket.backImage {
                Image(back)
                    .resizable()
                    .scaleEffect(x: reduceMotion ? 1 : -1)
                    .accessibilityLabel("Back of the \(ticket.name) ticket: stats and highlights")
                    .modifier(FaceVisibility(angle: angle, isFront: false, crossfadeTurned: reduceMotion ? turned : nil))
            }
        }
        .rotation3DEffect(.degrees(angle), axis: (x: 0, y: 1, z: 0), perspective: 0.5)
    }
}

// Shows the front or back face depending on the flip angle.
private struct FaceVisibility: ViewModifier, Animatable {
    var angle: Double
    let isFront: Bool
    // Reduce Motion: plain crossfade on the turned state instead of the 90° swap.
    let crossfadeTurned: Bool?

    var animatableData: Double {
        get { angle }
        set { angle = newValue }
    }

    func body(content: Content) -> some View {
        let showingFront = crossfadeTurned.map { !$0 } ?? (angle < 90)
        content
            .opacity(showingFront == isFront ? 1 : 0)
            .accessibilityHidden(showingFront != isFront)
    }
}

import SwiftUI

// A completed ticket lifted off the stack. Tap to turn it over; Open memory plays its Wrapped.
struct LiftedTicketOverlay: View {
    let ticket: CompletedTrek
    @Binding var turned: Bool
    let namespace: Namespace.ID
    let onPutBack: () -> Void
    let onOpenMemory: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var flip: Animation { reduceMotion ? .easeInOut(duration: 0.25) : .easeInOut(duration: 0.6) }

    var body: some View {
        ZStack(alignment: .top) {
            // Tapping the empty case around the ticket puts it back.
            Color.black.opacity(0.001)
                .ignoresSafeArea()
                .onTapGesture(perform: onPutBack)
                .accessibilityHidden(true)

            if turned {
                JourneyStyle.background.ignoresSafeArea().transition(.opacity)
            }

            FlipTicket(ticket: ticket, turned: turned, reduceMotion: reduceMotion)
                .frame(width: turned ? 295 : 260, height: turned ? 656 : 520)
                .matchedGeometryEffect(id: ticket.id, in: namespace)
                .shadow(color: .black.opacity(turned ? 0.4 : 0.55), radius: 40, y: 16)
                .modifier(TicketGlow(ticket: ticket, turned: turned))
                .padding(.top, JourneyStyle.y(turned ? 60 : 170))

            topButtons
            actions
                .padding(.top, JourneyStyle.y(turned ? 742 : 698))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    // Close and turn buttons.
    @ViewBuilder private var topButtons: some View {
        if turned {
            HStack(alignment: .top) {
                JourneyCircleButton(systemImage: "chevron.left", size: 40, fill: .white.opacity(0.16), label: "Turn back") { setTurned(false) }
                Spacer()
                JourneyCircleButton(systemImage: "xmark", size: 40, fill: .white.opacity(0.16), label: "Put back", action: onPutBack)
                    .padding(.top, 6)
            }
            .padding(.leading, 16)
            .padding(.trailing, 4)
            .transition(.opacity)
        } else {
            HStack {
                Spacer()
                JourneyCircleButton(systemImage: "xmark", size: 36, fill: .white.opacity(0.16), label: "Put back", action: onPutBack)
            }
            .padding(.trailing, 16)
            .padding(.top, JourneyStyle.y(118))
            .transition(.opacity)
        }
    }

    // Buttons under the ticket.
    private var actions: some View {
        HStack(spacing: 8) {
            if !ticket.isPartial {
                JourneyCapsuleButton(title: "Open memory", width: turned ? 214 : 168, action: onOpenMemory)
            }
            if ticket.backImage != nil {
                JourneyCapsuleButton(title: turned ? "Turn back" : "Turn over", width: turned ? 131 : 168,
                                     fill: .white.opacity(0.14)) { setTurned(!turned) }
            }
        }
    }

    // Turns the ticket over with the flip animation.
    private func setTurned(_ value: Bool) {
        withAnimation(flip) { turned = value }
    }
}

// Glow under the lifted ticket: rarity colour on the front, blue on the back.
private struct TicketGlow: ViewModifier {
    let ticket: CompletedTrek
    let turned: Bool
    func body(content: Content) -> some View {
        if turned {
            content.shadow(color: Color(hex: 0x5B8CFF).opacity(0.45), radius: 40)
        } else {
            content.rarityGlow(ticket.rarity)
        }
    }
}

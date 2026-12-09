import SwiftUI

// Completed adventures as tickets standing in a wooden crate, like flipping through records.
// The newest stands at the front; the ones behind show their top edges. Swipe up to tip the
// front ticket forward and bring the next one up, swipe down to stand it back up. Tap the
// front ticket to lift it out; tap a ticket's edge behind to flip to it.
struct CompletedStack: View {
    let tickets: [CompletedTrek]   // oldest first
    let lifted: CompletedTrek?
    let namespace: Namespace.ID
    // Ticket that plays the drop-in when it is added (FILE TO MY JOURNEY).
    var droppingID: String? = nil
    // Called when a different ticket stands at the front.
    var onFront: ((CompletedTrek) -> Void)? = nil
    let onTap: (CompletedTrek) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    // Index (newest = 0) of the ticket standing at the front.
    @State private var selected = 0
    // Drag in progress, in tickets (positive = flipping towards older ones).
    @State private var dragProgress: CGFloat = 0

    // Newest first, the way they stand in the crate.
    private var crate: [CompletedTrek] { tickets.reversed() }

    // Distance between the top edges of the tickets standing behind.
    private let edgeStep: CGFloat = 28
    // How far to drag to flip one ticket.
    private let flipDistance: CGFloat = 110

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            let crateTop = size.height * 0.60
            let crateBottom = size.height - 12
            let ticketHeight = min(size.height * 0.80, 560)
            let ticketWidth = ticketHeight * 0.5
            let position = CGFloat(selected) + dragProgress

            ZStack(alignment: .top) {
                // Back wall of the crate.
                crateBack(width: min(size.width - 28, ticketWidth + 70), top: crateTop - 34, bottom: crateBottom)

                ForEach(Array(crate.enumerated()), id: \.element.id) { i, ticket in
                    let d = CGFloat(i) - position
                    if d > -1.2 && d < 7 {
                        ticketView(ticket, index: i, depth: d, width: ticketWidth, height: ticketHeight)
                            .position(x: size.width / 2, y: crateBottom - ticketHeight / 2 - 18)
                            .zIndex(Double(-i))
                    }
                }

                // Front panel of the crate, over the lower part of every ticket.
                crateFront(width: min(size.width - 20, ticketWidth + 90), height: crateBottom - crateTop)
                    .position(x: size.width / 2, y: (crateTop + crateBottom) / 2)
                    .zIndex(100)
            }
            .frame(width: size.width, height: size.height)
            .contentShape(Rectangle())
            .gesture(flipGesture)
        }
        .opacity(lifted == nil ? 1 : 0.28)
        .sensoryFeedback(.selection, trigger: selected)
        .onChange(of: selected, initial: true) { if crate.indices.contains(selected) { onFront?(crate[selected]) } }
        .onChange(of: tickets.count) { _, _ in
            // A newly filed ticket drops in at the front.
            withAnimation(flipAnimation) { selected = 0 }
        }
        .accessibilityElement(children: .contain)
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: flip(to: selected + 1)
            case .decrement: flip(to: selected - 1)
            @unknown default: break
            }
        }
    }

    private var flipAnimation: Animation {
        reduceMotion ? .easeOut(duration: 0.25) : .spring(duration: 0.45, bounce: 0.18)
    }

    // One ticket in the crate. depth 0 = standing at the front, > 0 = behind, < 0 = tipped forward.
    @ViewBuilder
    private func ticketView(_ ticket: CompletedTrek, index i: Int, depth d: CGFloat, width: CGFloat, height: CGFloat) -> some View {
        let behind = max(d, 0)
        let forward = min(d, 0)                   // −1 … 0
        let isFront = abs(d) < 0.5
        Group {
            if lifted?.id == ticket.id {
                Color.clear.frame(width: width, height: height)
            } else {
                CompletedTicketImage(ticket: ticket)
                    .frame(width: width, height: height)
                    .overlay(Color.black.opacity(min(0.12 * behind, 0.55)).clipShape(RoundedRectangle(cornerRadius: 10)))
                    .matchedGeometryEffect(id: ticket.id, in: namespace)
                    .shadow(color: .black.opacity(0.5), radius: 14, y: 6)
                    .rarityGlow(ticket.rarity, strength: isFront ? 0.6 : 0)
            }
        }
        .scaleEffect(1 - 0.02 * behind, anchor: .bottom)
        .offset(y: -edgeStep * behind - (isFront ? 6 : 0))
        // Tipping forward: falls towards you over the front of the crate.
        .rotation3DEffect(.degrees(Double(forward) * 70), axis: (x: 1, y: 0, z: 0), anchor: .bottom, perspective: 0.55)
        .opacity(forward < -0.9 ? 0 : 1)
        .onTapGesture {
            if isFront { onTap(ticket) } else { flip(to: i) }
        }
        .transition(ticket.id == droppingID ? .ticketDropIn : .opacity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(ticket.name), \(ticket.date)")
        .accessibilityHint(isFront ? "Lifts the ticket" : "Flips to this ticket")
        .accessibilityAddTraits(.isButton)
        .accessibilityHidden(d < -0.5 || d > 4)
    }

    // Vertical swipes flip through the crate.
    private var flipGesture: some Gesture {
        DragGesture(minimumDistance: 10)
            .onChanged { value in
                let raw = -value.translation.height / flipDistance
                // Rubber-band past the first and last ticket.
                let target = CGFloat(selected) + raw
                let limit = CGFloat(max(crate.count - 1, 0))
                let clamped = target < 0 ? target / 3 : (target > limit ? limit + (target - limit) / 3 : target)
                dragProgress = clamped - CGFloat(selected)
            }
            .onEnded { value in
                let projected = -value.predictedEndTranslation.height / flipDistance
                let step = Int((CGFloat(selected) + (dragProgress * 0.6 + projected * 0.4)).rounded())
                flip(to: step)
            }
    }

    private func flip(to index: Int) {
        let clamped = min(max(index, 0), max(crate.count - 1, 0))
        withAnimation(flipAnimation) {
            selected = clamped
            dragProgress = 0
        }
    }

    // Dark inside of the crate behind the tickets.
    private func crateBack(width: CGFloat, top: CGFloat, bottom: CGFloat) -> some View {
        UnevenRoundedRectangle(topLeadingRadius: 6, topTrailingRadius: 6, style: .continuous)
            .fill(LinearGradient(colors: [Color(hex: 0x1A140E), Color(hex: 0x0E0B08)], startPoint: .top, endPoint: .bottom))
            .frame(width: width, height: bottom - top)
            .overlay(alignment: .top) {
                Rectangle().fill(Color(hex: 0x5A4632)).frame(height: 3)
            }
            .offset(y: top)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    // Wooden front panel with the selected ticket's label and the hint.
    private func crateFront(width: CGFloat, height: CGFloat) -> some View {
        let current = crate.indices.contains(selected) ? crate[selected] : nil
        return ZStack {
            // Planks.
            VStack(spacing: 2) {
                ForEach(0..<3, id: \.self) { plank in
                    LinearGradient(colors: [Color(hex: plank == 1 ? 0x6E5338 : 0x654B31), Color(hex: 0x4A3622)],
                                   startPoint: .top, endPoint: .bottom)
                        .overlay(alignment: .top) { Rectangle().fill(.white.opacity(0.08)).frame(height: 1) }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Color(hex: 0x2B1F14), lineWidth: 2))
            .shadow(color: .black.opacity(0.55), radius: 18, y: -6)

            // Card-holder label on the front, like a record bin divider.
            VStack(spacing: 4) {
                Text("WYLD · FIELD RECORDS")
                    .font(NewspaperFont.system(size: 9, weight: .bold))
                    .tracking(1.6)
                    .foregroundStyle(WyldPalette.ink.opacity(0.65))
                if let current {
                    Text(current.name)
                        .font(WyldType.display(22, relativeTo: .title3))
                        .foregroundStyle(WyldPalette.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .contentTransition(.opacity)
                    Text(current.isPartial ? "\(current.date) · partial trek" : "\(current.date) · \(current.distance) · \(current.duration)")
                        .font(NewspaperFont.system(size: 12))
                        .foregroundStyle(WyldPalette.inkSoft)
                        .lineLimit(1)
                }
                Text("\(min(selected + 1, crate.count)) of \(crate.count) · swipe to flip · tap to lift")
                    .font(NewspaperFont.system(size: 10))
                    .foregroundStyle(WyldPalette.inkSoft.opacity(0.85))
                    .padding(.top, 2)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .frame(width: width - 56)
            .background(WyldPalette.cream, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).strokeBorder(WyldPalette.sepia.opacity(0.5), lineWidth: 1))
            .shadow(color: .black.opacity(0.35), radius: 4, y: 2)
            .animation(.easeOut(duration: 0.2), value: selected)
        }
        .frame(width: width, height: height)
        .accessibilityElement(children: .combine)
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

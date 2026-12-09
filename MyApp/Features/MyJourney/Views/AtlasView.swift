import SwiftUI

// The Atlas: an illustrated map with a pin for every trek. Collected cards can be opened from here.
struct AtlasView: View {
    let tickets: [CompletedTrek]
    let onOpenCard: (String) -> Void
    // Stamps moved here from the My Journey header (the profile avatar took its place).
    var onOpenStamps: (() -> Void)? = nil
    @Environment(\.dismiss) private var dismiss

    // One place on the map; ticketID links it to a completed ticket.
    private struct Pin { let name: String; let x: CGFloat; let y: CGFloat; let ticketID: String?; let ring: UInt32 }

    private let pins: [Pin] = [
        Pin(name: "Bhimashankar", x: 226, y: 270, ticketID: nil, ring: 0xF9C74F),
        Pin(name: "Pawna Lake", x: 110, y: 330, ticketID: nil, ring: 0x9D8CFF),
        Pin(name: "Kumbhe", x: 250, y: 520, ticketID: nil, ring: 0x58D69B),
        Pin(name: "Visapur", x: 180, y: 430, ticketID: "visapur-fort", ring: 0),
        Pin(name: "Lohagad", x: 150, y: 470, ticketID: "lohagad-fort", ring: 0),
        Pin(name: "Andharban", x: 90, y: 600, ticketID: "andharban", ring: 0),
        Pin(name: "Devkund", x: 220, y: 640, ticketID: "devkund-waterfall", ring: 0),
    ]

    var body: some View {
        GeometryReader { geo in
            let scale = max(geo.size.width / 393, geo.size.height / 852)
            ZStack(alignment: .topLeading) {
                Image("Journey/map-atlas").resizable().frame(width: 393, height: 852)
                    .overlay(Color.black.opacity(0.3))   // the recording shows the tile dimmed under the pins
                    .accessibilityLabel("Illustrated map of your treks")
                ForEach(pins, id: \.name) { pin in
                    pinView(pin).offset(x: pin.x, y: pin.y)
                }
                legend.offset(x: 20, y: 680)
            }
            .frame(width: 393, height: 852, alignment: .topLeading)
            .scaleEffect(scale)
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .ignoresSafeArea()
        .overlay(alignment: .top) {
            LinearGradient(colors: [Color(hex: 0x07090E, opacity: 0.92), Color(hex: 0x07090E, opacity: 0)],
                           startPoint: .top, endPoint: .bottom)
                .frame(height: 240)
                .ignoresSafeArea()
                .allowsHitTesting(false)
        }
        .overlay(alignment: .top) {
            // Same back button as the trail page.
            HStack {
                PhotoGlassButton(systemImage: WYLDIcon.back.sfSymbol) { dismiss() }
                    .accessibilityLabel("Back")
                Spacer()
                if let onOpenStamps {
                    PhotoGlassButton(systemImage: "square.dashed", action: onOpenStamps)
                        .accessibilityLabel("Stamps")
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
        }
        .toolbar(.hidden, for: .navigationBar)
        .swipeBackEnabled()
    }

    // A pin with its name; tapping a collected one opens its card.
    @ViewBuilder private func pinView(_ pin: Pin) -> some View {
        let ticket = pin.ticketID.flatMap { id in tickets.first { $0.id == id } }
        let label = HStack(spacing: 8) {
            if let ticket {
                Image(systemName: "diamond.fill")
                    .font(NewspaperFont.system(size: 8))
                    .foregroundStyle(ticket.rarity.color)
                    .frame(width: 18, height: 18)
                    .background(Circle().stroke(ticket.rarity.color, lineWidth: 2))
            } else {
                Circle().stroke(Color(hex: pin.ring), lineWidth: 3).frame(width: 14, height: 14)
            }
            Text(pin.name).font(NewspaperFont.system(size: 13, weight: .semibold)).foregroundStyle(.white)
        }
        .padding(.leading, 8).padding(.trailing, 12)
        .frame(height: 32)
        .background(Color(hex: 0x0B0D10, opacity: 0.88), in: Capsule())

        if let ticket {
            Button { onOpenCard(ticket.id) } label: { label }
                .buttonStyle(PressScaleStyle())
                .accessibilityLabel("\(pin.name), \(ticket.rarity.rawValue) card")
                .accessibilityHint("Shows this ticket in Completed")
        } else {
            label.accessibilityLabel("\(pin.name), ticket waiting")
        }
    }

    // Key explaining the pin shapes.
    private var legend: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("○ Ticket waiting · ◆ Card collected (emblem = rarity)")
                .font(NewspaperFont.system(size: 14, weight: .semibold)).foregroundStyle(.white)
            Text("Positions are approximate on this illustrated map.")
                .font(NewspaperFont.system(size: 12)).foregroundStyle(.white.opacity(0.7))
        }
        .padding(.horizontal, 16)
        .frame(width: 353, height: 84, alignment: .leading)
        .background(Color(hex: 0x0B0D10, opacity: 0.88), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

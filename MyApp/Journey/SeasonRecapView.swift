import SwiftUI

/// Season recap (Figma MJ/16-1 … 16-4), opened with ✦ on Completed.
/// Tap to advance; ‹ goes back (dismisses on slide 1); ▷ turns on 5 s auto-advance; ✕ dismisses.
struct SeasonRecapView: View {
    let tickets: [CompletedTrek]

    @Environment(\.dismiss) private var dismiss
    @State private var slide = 0
    @State private var playing = false
    @State private var progress: CGFloat = 1

    private let slideCount = 4
    private let cream = Color(hex: 0xF4EFE4)

    private var background: Color {
        Color(hex: [0x1E3326, 0x14130F, 0x2A1E36, 0x14130F][slide])
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            background.ignoresSafeArea()
            slideContent
                .id(slide)
                .transition(.opacity)
            chrome
        }
        .contentShape(Rectangle())
        .onTapGesture { advance() }
        .animation(.easeInOut(duration: 0.35), value: slide)
        .task(id: TimerKey(slide: slide, playing: playing)) { await runTimer() }
        .accessibilityAction(named: "Next slide") { advance() }
    }

    // MARK: Chrome

    private var chrome: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Five position dashes, 69 × 3 (Figma) — the fifth stays dim on the last card.
            StoryDashes(count: 5, index: slide, progress: playing ? progress : 1, color: cream, width: 69)
                .frame(maxWidth: .infinity)
            HStack(spacing: 12) {
                JourneyCircleButton(systemImage: "chevron.left", size: 40, fill: .white.opacity(0.1), tint: cream,
                                    label: slide == 0 ? "Close" : "Previous") { back() }
                Text("YOUR MONSOON · JUN–OCT 2026")
                    .font(.martian(11, semibold: true))
                    .foregroundStyle(cream.opacity(0.8))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 0)
                JourneyCircleButton(systemImage: playing ? "pause.fill" : "play", size: 32, fill: .white.opacity(0.1), tint: cream,
                                    label: playing ? "Pause" : "Play") { playing.toggle() }
                JourneyCircleButton(systemImage: "xmark", size: 32, fill: .white.opacity(0.1), tint: cream, label: "Close") { dismiss() }
            }
            .padding(.horizontal, 16)
        }
        .padding(.top, 2)
    }

    // MARK: Slides

    @ViewBuilder private var slideContent: some View {
        switch slide {
        case 0: opening
        case 1: everywhere
        case 2: trailStyle
        default: cardsKept
        }
    }

    private var opening: some View {
        ZStack(alignment: .topLeading) {
            // The art is wider than the screen (491 pt); an overlay keeps it from widening the slide.
            Color.clear
                .overlay(alignment: .top) {
                    Image("Journey/recap-opening-art")
                        .resizable()
                        .frame(width: 491, height: 458)
                        .padding(.top, JourneyStyle.y(424))
                        .accessibilityHidden(true)
                }
                .clipped()
            VStack(alignment: .leading, spacing: 18) {
                Text("Your monsoon,\n2026").font(.anek(40, extraBold: true)).foregroundStyle(cream)
                Text("Six treks between the first rains and the last of the bloom.")
                    .font(.system(size: 17)).foregroundStyle(cream.opacity(0.85))
            }
            .padding(.horizontal, 20)
            .padding(.top, 86)
        }
        .ignoresSafeArea(edges: .bottom)
    }

    private var everywhere: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Everywhere you went").font(.anek(34, extraBold: true)).foregroundStyle(cream)
                .padding(.top, 86)
            Image("Journey/recap-area-map")
                .resizable()
                .frame(width: 353, height: 300)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .frame(maxWidth: .infinity)
                .padding(.top, 20)
                .accessibilityLabel("Sample map of the season's treks")
            HStack(alignment: .top) {
                total("TREKS", "6")
                Spacer()
                total("ON FOOT", "48.6 km")
                Spacer()
                total("CLIMBED", "+1,520 m")
            }
            .padding(.top, 30)
            Text("Calculated from your recorded treks only.")
                .font(.system(size: 13)).foregroundStyle(JourneyStyle.muted)
                .padding(.top, 40)
            Spacer()
        }
        .padding(.horizontal, 20)
    }

    private func total(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).font(.martian(12)).foregroundStyle(cream.opacity(0.8))
            Text(value).font(.system(size: 24, weight: .bold)).foregroundStyle(cream)
        }
        .accessibilityElement(children: .combine)
    }

    private var trailStyle: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("YOUR TRAIL STYLE").font(.martian(12, semibold: true)).foregroundStyle(Color(hex: 0xB892F2))
                .padding(.top, 96)
            Text("Fort collector").font(.anek(40, extraBold: true)).foregroundStyle(cream)
                .padding(.top, 10)
            Text("Rajmachi and Visapur, plus a turned-back attempt at Lohagad. This is our reading of your season, not a ranking.")
                .font(.system(size: 17)).foregroundStyle(cream.opacity(0.85))
                .padding(.top, 16)
            Image("Journey/recap-fort-glyph")
                .resizable()
                .frame(width: 120, height: 120)
                .frame(maxWidth: .infinity)
                .padding(.top, 90)
                .accessibilityHidden(true)
            Spacer()
        }
        .padding(.horizontal, 20)
    }

    private var kept: [CompletedTrek] {
        ["visapur-fort", "devkund-waterfall", "andharban"].compactMap { id in tickets.first { $0.id == id } }
    }

    private var cardsKept: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Cards you kept").font(.anek(34, extraBold: true)).foregroundStyle(cream)
                .padding(.top, 86)
            ZStack {
                ForEach(Array(kept.enumerated()), id: \.element.id) { i, ticket in
                    Color.clear
                        .frame(width: 168, height: 246)
                        .overlay(alignment: .top) { Image(ticket.ticketImage).resizable().scaledToFill() }
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .rarityGlow(ticket.rarity, strength: 0.7)
                        .rotationEffect(.degrees([-8, 0, 8][min(i, 2)]))
                        .offset(x: [-105, 0, 105][min(i, 2)], y: i == 1 ? -10 : 8)
                        .zIndex(i == 1 ? 1 : 0)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 34)
            Text("3 tickets kept · 2 Rare, 1 Uncommon")
                .font(.system(size: 15)).foregroundStyle(cream.opacity(0.8))
                .padding(.top, 60)
            Spacer()
            ShareLink(item: "My monsoon 2026 on WYLD: 6 treks · 48.6 km on foot · +1,520 m climbed.") {
                Text("Share my season")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .background(JourneyStyle.laterite, in: Capsule())
            }
            Text("Exact locations are left out of the shared image.")
                .font(.system(size: 12)).foregroundStyle(JourneyStyle.muted)
                .frame(maxWidth: .infinity)
                .padding(.top, 14)
                .padding(.bottom, 20)
        }
        .padding(.horizontal, 20)
    }

    // MARK: Behaviour

    private func advance() { if slide < slideCount - 1 { slide += 1 } }

    private func back() {
        if slide == 0 { dismiss() } else { slide -= 1 }
    }

    private func runTimer() async {
        var reset = Transaction()
        reset.disablesAnimations = true
        guard playing, slide < slideCount - 1 else { withTransaction(reset) { progress = 1 }; return }
        withTransaction(reset) { progress = 0 }
        try? await Task.sleep(for: .milliseconds(30))
        withAnimation(.linear(duration: 5)) { progress = 1 }
        try? await Task.sleep(for: .seconds(5))
        guard !Task.isCancelled else { return }
        advance()
    }

    private struct TimerKey: Hashable { let slide: Int; let playing: Bool }
}

// MARK: - Atlas (V/18)

struct AtlasView: View {
    let tickets: [CompletedTrek]
    let onOpenCard: (String) -> Void
    @Environment(\.dismiss) private var dismiss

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
                    .accessibilityLabel("Sample map of your treks")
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
            HStack {
                Text("My Journey").font(.anek(34)).foregroundStyle(.white).accessibilityAddTraits(.isHeader)
                Spacer()
                JourneyCircleButton(systemImage: "map", fill: .white, tint: JourneyStyle.ink, label: "Close map") { dismiss() }
                    .accessibilityAddTraits(.isSelected)
            }
            .padding(.leading, 20)
            .padding(.trailing, 16)
        }
        .toolbar(.hidden, for: .navigationBar)
        .swipeBackEnabled()
    }

    @ViewBuilder private func pinView(_ pin: Pin) -> some View {
        let ticket = pin.ticketID.flatMap { id in tickets.first { $0.id == id } }
        let label = HStack(spacing: 8) {
            if let ticket {
                Image(systemName: "diamond.fill")
                    .font(.system(size: 8))
                    .foregroundStyle(ticket.rarity.color)
                    .frame(width: 18, height: 18)
                    .background(Circle().stroke(ticket.rarity.color, lineWidth: 2))
            } else {
                Circle().stroke(Color(hex: pin.ring), lineWidth: 3).frame(width: 14, height: 14)
            }
            Text(pin.name).font(.system(size: 13, weight: .semibold)).foregroundStyle(.white)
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

    private var legend: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("○ Ticket waiting · ◆ Card collected (emblem = rarity)")
                .font(.system(size: 14, weight: .semibold)).foregroundStyle(.white)
            Text("Sample positions — this map tile isn't georeferenced yet.")
                .font(.system(size: 12)).foregroundStyle(.white.opacity(0.7))
        }
        .padding(.horizontal, 16)
        .frame(width: 353, height: 84, alignment: .leading)
        .background(Color(hex: 0x0B0D10, opacity: 0.88), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

// MARK: - Stamps (J/14b)

struct StampsView: View {
    let onAtlas: () -> Void
    @Environment(\.dismiss) private var dismiss

    private let stamps = ["stamp-1-karvi-in-bloom", "stamp-2-thrush", "stamp-3-blue-mormon", "stamp-4-bladderwort",
                          "stamp-5-smithia", "stamp-6-pond-heron", "stamp-7-crimson-rose", "stamp-8-locked"]
    private let names = ["Karvi in bloom", "Thrush", "Blue Mormon", "Bladderwort", "Smithia", "Pond heron", "Crimson Rose", "Locked stamp"]

    var body: some View {
        ZStack(alignment: .top) {
            LinearGradient(stops: [.init(color: Color(hex: 0x13261B), location: 0),
                                   .init(color: Color(hex: 0x0D1A12), location: 0.6),
                                   .init(color: Color(hex: 0x080F0A), location: 1)],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            Ellipse().fill(Color(hex: 0x2E7A39, opacity: 0.25))
                .frame(width: 520, height: 260)
                .blur(radius: 60)
                .position(x: -63 + 260, y: 520 + 130)
                .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Text("FIELD STAMPS · 7 FINDS · SAMPLE")
                        .font(.martian(12))
                        .foregroundStyle(JourneyStyle.muted)
                        .padding(.leading, 20)
                        .padding(.top, JourneyStyle.y(170) - 56)
                    LazyVGrid(columns: [GridItem(.fixed(185), spacing: 0), GridItem(.fixed(185), spacing: 0)], spacing: -10) {
                        ForEach(Array(stamps.enumerated()), id: \.offset) { i, name in
                            Image("Journey/\(name)")
                                .resizable()
                                .scaledToFit()
                                .frame(width: 185, height: 228)
                                .accessibilityLabel(names[i])
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 14)
                    .padding(.bottom, 120)
                }
            }
            .scrollIndicators(.hidden)
            .safeAreaInset(edge: .top, spacing: 0) { header }
        }
        .toolbar(.hidden, for: .navigationBar)
        .swipeBackEnabled()
    }

    private var header: some View {
        HStack(spacing: 12) {
            JourneyCircleButton(systemImage: "chevron.left", size: 40, label: "Back") { dismiss() }
            Text("Stamps").font(.anek(34, extraBold: true)).foregroundStyle(JourneyStyle.text)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            JourneyCircleButton(systemImage: "map", label: "Atlas", action: onAtlas)
        }
        .padding(.leading, 16)
        .padding(.trailing, 16)
        .frame(height: 56)
    }
}

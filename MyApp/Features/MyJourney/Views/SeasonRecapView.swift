import SwiftUI

// Season recap (Figma MJ/16), four story slides opened with ✦ on Completed.
// Tap for the next slide; ▷ plays them every 5 s.
struct SeasonRecapView: View {
    let tickets: [CompletedTrek]

    @Environment(\.dismiss) private var dismiss
    // Current slide, auto-play, and how full the current dash is.
    // Kept in the view because the timer and the animations are tied together.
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

    // Progress dashes and the back, play and close buttons.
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

    // The slide for the current index.
    @ViewBuilder private var slideContent: some View {
        switch slide {
        case 0: opening
        case 1: everywhere
        case 2: trailStyle
        default: cardsKept
        }
    }

    // Slide 1: opening.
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
                Text("Your monsoon,\n2026").font(WyldType.display(42, relativeTo: .largeTitle)).foregroundStyle(cream)
                Text("Six treks between the first rains and the last of the bloom.")
                    .font(NewspaperFont.system(size: 17)).foregroundStyle(cream.opacity(0.85))
            }
            .padding(.horizontal, 20)
            .padding(.top, 86)
        }
        .ignoresSafeArea(edges: .bottom)
    }

    // Slide 2: everywhere you went, with totals.
    private var everywhere: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Everywhere you went").font(WyldType.display(36, relativeTo: .largeTitle)).foregroundStyle(cream)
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
                .font(NewspaperFont.system(size: 13)).foregroundStyle(JourneyStyle.muted)
                .padding(.top, 40)
            Spacer()
        }
        .padding(.horizontal, 20)
    }

    // One total (label and big number).
    private func total(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).font(.martian(12)).foregroundStyle(cream.opacity(0.8))
            Text(value).font(WyldType.display(28, relativeTo: .title2)).foregroundStyle(cream)
        }
        .accessibilityElement(children: .combine)
    }

    // Slide 3: your trail style.
    private var trailStyle: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("YOUR TRAIL STYLE").font(.martian(12, semibold: true)).foregroundStyle(Color(hex: 0xB892F2))
                .padding(.top, 96)
            Text("Fort collector").font(WyldType.display(42, relativeTo: .largeTitle)).foregroundStyle(cream)
                .padding(.top, 10)
            Text("Rajmachi and Visapur, plus a turned-back attempt at Lohagad. This is our reading of your season, not a ranking.")
                .font(NewspaperFont.system(size: 17)).foregroundStyle(cream.opacity(0.85))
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

    // Slide 4: the cards you kept.
    private var cardsKept: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Cards you kept").font(WyldType.display(36, relativeTo: .largeTitle)).foregroundStyle(cream)
                .padding(.top, 86)
            ZStack {
                ForEach(Array(kept.enumerated()), id: \.element.id) { i, ticket in
                    Color.clear
                        .frame(width: 168, height: 246)
                        .overlay(alignment: .top) { TicketFrontFace(ticket: ticket).scaledToFill() }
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
                .font(NewspaperFont.system(size: 15)).foregroundStyle(cream.opacity(0.8))
                .padding(.top, 60)
            Spacer()
            ShareLink(item: "My monsoon 2026 on WYLD: 6 treks · 48.6 km on foot · +1,520 m climbed.") {
                Text("Share my season")
                    .font(NewspaperFont.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .background(JourneyStyle.laterite, in: Capsule())
            }
            Text("Exact locations are left out of the shared image.")
                .font(NewspaperFont.system(size: 12)).foregroundStyle(JourneyStyle.muted)
                .frame(maxWidth: .infinity)
                .padding(.top, 14)
                .padding(.bottom, 20)
        }
        .padding(.horizontal, 20)
    }

    // Next slide (stops on the last one).
    private func advance() { if slide < slideCount - 1 { slide += 1 } }

    // Previous slide, or close on the first.
    private func back() {
        if slide == 0 { dismiss() } else { slide -= 1 }
    }

    // Auto-advance: fills the dash for 5 s, then moves on.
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

    // The timer restarts when either of these changes.
    private struct TimerKey: Hashable { let slide: Int; let playing: Bool }
}

import SwiftUI
import Photos

// Trek complete (RV/01–04): pull the stub off the pass, the card rises, then its rarity shows.
struct TrekRevealScreen: View {
    let run: TrekRun
    let ticket: CompletedTrek
    let onBackToReview: () -> Void
    let onCard: () -> Void

    // The steps of the reveal.
    enum Phase { case pass, rising, reveal }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    // Reveal step and the stub's drag and fall. Kept in the view because they are all animation.
    @State private var phase: Phase = .pass
    @State private var stubOffset: CGSize = .zero
    @State private var stubFalling = false
    @State private var stubGone = false
    @State private var ticketUp = false
    @State private var glowPulse = false
    @State private var showsRarityInfo = false
    @State private var tearHaptic = false

    private let passWidth: CGFloat = 359
    private let passHeight: CGFloat = 183
    private let stubWidth: CGFloat = 104

    init(run: TrekRun, ticket: CompletedTrek, onBackToReview: @escaping () -> Void, onCard: @escaping () -> Void) {
        self.run = run
        self.ticket = ticket
        self.onBackToReview = onBackToReview
        self.onCard = onCard
        if run.revealDone {
            _phase = State(initialValue: .reveal)
            _stubGone = State(initialValue: true)
            _ticketUp = State(initialValue: true)
        }
    }

    var body: some View {
        ZStack(alignment: .top) {
            Color(hex: 0x141210).ignoresSafeArea()
            RadialGradient(colors: [TrekColor.gold.opacity(phase == .pass ? 0 : 0.18), .clear],
                           center: .init(x: 0.5, y: 0.45), startRadius: 10, endRadius: 320)
                .ignoresSafeArea()

            titleBlock
                .opacity(phase == .pass ? 1 : 0)   // RV/03: only the rising card once the stub is torn

            // Ticket rises from behind the pass (13), then settles for the rarity reveal (14).
            ticketView
            passView

            if phase == .reveal { revealDetails.transition(.opacity) }

            topBar
        }
        .sensoryFeedback(.success, trigger: tearHaptic)
        .sheet(isPresented: $showsRarityInfo) {
            // A recorded trek explains its own score; sample tickets keep the tier list.
            if let score = ticket.record?.score { RarityInfoSheet(score: score) } else { TrekRarityInfoSheet() }
        }
    }

    // Back and the rarity info button.
    private var topBar: some View {
        HStack {
            JourneyCircleButton(systemImage: "chevron.left", size: 40, fill: .white.opacity(0.16), label: "Back") { back() }
            Spacer()
            Button("Skip", action: onCard)
                .font(NewspaperFont.system(size: 17))
                .foregroundStyle(JourneyStyle.text)
                .frame(minWidth: 44, minHeight: 44)
        }
        .padding(.horizontal, 16)
    }

    // "Trek complete" title (only before the tear).
    private var titleBlock: some View {
        VStack(spacing: 8) {
            Text("Trek complete").font(WyldType.display(28, relativeTo: .title)).foregroundStyle(JourneyStyle.text)
            if phase == .pass {
                Text("\(ticket.duration) · \(ticket.distance)\(ticket.climb.map { " · \($0)" } ?? ""). Tear off the stub of your trek ticket to reveal your Adventure Card.")
                    .font(NewspaperFont.system(size: 14))
                    .foregroundStyle(JourneyStyle.text.opacity(0.65))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
            }
        }
        .padding(.top, JourneyStyle.y(100))
    }

    // The pass artwork.
    @ViewBuilder private var passArt: some View {
        if let image = run.pass.detailImage {
            Image(image).resizable()
        } else {
            TrekTicketView(scheduled: run.pass)
        }
    }

    // The pass with its tearable stub.
    private var passView: some View {
        ZStack(alignment: .topLeading) {
            // Body: left 255 pt of the pass.
            passArt
                .frame(width: passWidth, height: passHeight)
                .mask(alignment: .leading) { Rectangle().frame(width: passWidth - stubWidth) }
                .scaleEffect(phase == .pass ? 1 : 0.72, anchor: .bottomLeading)
                .offset(x: phase == .pass ? 0 : -6, y: phase == .pass ? 0 : 300)
                .opacity(phase == .reveal ? 0 : 1)

            if !stubGone {
                ZStack(alignment: .topLeading) {
                    passArt
                        .frame(width: passWidth, height: passHeight)
                        .mask(alignment: .trailing) { Rectangle().frame(width: stubWidth) }
                    readyWindow
                }
                .frame(width: passWidth, height: passHeight)
                .background(alignment: .trailing) {
                    RadialGradient(colors: [TrekColor.gold.opacity(0.55), .clear], center: .center, startRadius: 4, endRadius: 120)
                        .frame(width: 240, height: 260)
                        .offset(x: 70)
                        .opacity(stubFalling ? 0 : 1)
                        .allowsHitTesting(false)
                }
                .rotationEffect(.degrees(stubRotation), anchor: .init(x: (passWidth - stubWidth) / passWidth, y: 0))
                .offset(stubOffset)
                .opacity(stubFalling ? 0 : 1)
                .contentShape(Rectangle().offset(x: passWidth - stubWidth).size(width: stubWidth, height: passHeight))
                .gesture(tearGesture)
                .onTapGesture { if phase == .pass { tear() } }
                .accessibilityAddTraits(.isButton)
                .accessibilityLabel("Trek ticket stub")
                .accessibilityHint("Tears off the stub to reveal your Adventure Card")
            }

            if phase == .pass && !stubFalling {
                pullHint.offset(x: 180, y: passHeight + 30)
            }
        }
        .frame(width: passWidth, height: passHeight, alignment: .topLeading)
        .frame(maxWidth: .infinity)
        .padding(.top, JourneyStyle.y(300))
    }

    // Sealed window on the stub: "READY · TEAR TO REVEAL".
    private var readyWindow: some View {
        VStack(spacing: 2) {
            Image(systemName: "sparkle").font(NewspaperFont.system(size: 12, weight: .bold))
            Text("READY").font(.martian(8, semibold: true))
            Text("TEAR TO REVEAL").font(.martian(5))
        }
        .foregroundStyle(JourneyStyle.ink.opacity(0.75))
        .frame(width: 76, height: 70)
        .background(
            LinearGradient(colors: [Color(hex: 0xE7F0FF), Color(hex: 0xF7E3F3), Color(hex: 0xE6F7EE)],
                           startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 6, style: .continuous)
        )
        .offset(x: 270, y: 108)
        .accessibilityHidden(true)
    }

    // "Pull the stub" hint.
    private var pullHint: some View {
        HStack(alignment: .top, spacing: 4) {
            Text("Pull the stub").font(NewspaperFont.system(size: 13, weight: .semibold)).foregroundStyle(TrekColor.gold)
            Image(systemName: "arrow.turn.up.right").font(NewspaperFont.system(size: 18, weight: .medium)).foregroundStyle(TrekColor.gold)
                .offset(y: -12)
        }
        .accessibilityHidden(true)
    }

    private var stubRotation: Double {
        if stubFalling { return 40 }
        return min(18, max(0, Double(stubOffset.width + stubOffset.height) / 5))
    }

    private var tearGesture: some Gesture {
        DragGesture(minimumDistance: 2)
            .onChanged { value in
                guard phase == .pass, !stubFalling else { return }
                stubOffset = CGSize(width: max(0, value.translation.width), height: max(0, value.translation.height))
            }
            .onEnded { value in
                guard phase == .pass, !stubFalling else { return }
                let distance = max(value.translation.width, value.translation.height)
                let flick = max(value.predictedEndTranslation.width, value.predictedEndTranslation.height)
                if distance > 60 || flick > 160 {
                    tear()
                } else {
                    withAnimation(.spring(duration: 0.35, bounce: 0.3)) { stubOffset = .zero }
                }
            }
    }

    // The earned ticket, rising out of the pass: the same ticket My Journey files.
    private var ticketView: some View {
        let width: CGFloat = phase == .reveal ? 240 : 168
        let top: CGFloat = phase == .reveal ? JourneyStyle.y(195) : JourneyStyle.y(135)
        return TicketCanvas(scale: width / CompletedTicketView.size.width) {
            CompletedTicketView(ticket: ticket.journeyTicket(), flipAngle: 0)
        }
            .rarityGlow(ticket.rarity, strength: phase == .reveal ? (glowPulse ? 1.6 : 1) : 0.6)
            .shadow(color: TrekColor.gold.opacity(phase == .rising ? 0.35 : 0), radius: 50, y: 20)
            .scaleEffect(ticketUp ? 1 : 0.6)
            .offset(y: ticketUp ? 0 : 300)
            .opacity(ticketUp ? 1 : 0)
            .frame(maxWidth: .infinity)
            .padding(.top, top)
            .accessibilityLabel("\(ticket.name) Adventure Card, \(ticket.rarity.rawValue)")
    }

    // Rarity name, NEW chip and the button to the card.
    private var revealDetails: some View {
        VStack(spacing: 0) {
            HStack {
                Text("NEW")
                    .font(NewspaperFont.system(size: 12, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10).frame(height: 24)
                    .background(JourneyStyle.laterite, in: Capsule())
                Spacer()
            }
            .padding(.leading, 64)
            .padding(.top, JourneyStyle.y(98))
            Spacer()
            Text("\(ticket.rarity.rawValue.uppercased()) · SCORE \(ticket.record?.score.total ?? 48)")
                .font(.martian(12))
                .foregroundStyle(ticket.rarity == .rare ? Color(hex: 0x6EA8FF) : ticket.rarity.color)
            Button("How rarity works") { showsRarityInfo = true }
                .font(NewspaperFont.system(size: 12))
                .foregroundStyle(JourneyStyle.text.opacity(0.55))
                .padding(.top, 22)
            JourneyCapsuleButton(title: "View your card", width: 353, height: 54, fill: JourneyStyle.laterite,
                                 font: NewspaperFont.system(size: 17, weight: .semibold), action: onCard)
                .padding(.top, 16)
                .padding(.bottom, 8)
        }
    }

    // Tears the stub off, then raises the card and shows the rarity.
    private func tear() {
        guard phase == .pass, !stubFalling else { return }
        tearHaptic.toggle()
        withAnimation(reduceMotion ? .easeOut(duration: 0.3) : .spring(duration: 0.6, bounce: 0.1)) {
            stubFalling = true
            stubOffset = CGSize(width: 240, height: 520)
        }
        Task {
            try? await Task.sleep(for: .milliseconds(450))
            stubGone = true
            withAnimation(reduceMotion ? .easeOut(duration: 0.3) : .spring(duration: 0.6, bounce: 0.15)) { phase = .rising }
            withAnimation(.easeOut(duration: 0.7)) { ticketUp = true }
            try? await Task.sleep(for: .milliseconds(1300))
            guard phase == .rising else { return }
            withAnimation(reduceMotion ? .easeOut(duration: 0.3) : .spring(duration: 0.6, bounce: 0.15)) { phase = .reveal }
            run.revealDone = true
            if !reduceMotion {
                withAnimation(.easeInOut(duration: 0.45).delay(0.3)) { glowPulse = true }
                try? await Task.sleep(for: .milliseconds(800))
                withAnimation(.easeInOut(duration: 0.6)) { glowPulse = false }
            }
        }
    }

    // ‹ goes back one step: rarity reveal → torn pass (start again), pass → review.
    private func back() {
        if phase == .pass {
            onBackToReview()
            return
        }
        run.revealDone = false
        withAnimation(.easeInOut(duration: 0.35)) {
            phase = .pass
            ticketUp = false
            stubGone = false
            stubFalling = false
            stubOffset = .zero
        }
    }
}

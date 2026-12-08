import SwiftUI
import CoreMotion

/// RV/01–04 · Tear the stub off your boarding pass to reveal the Adventure Card.
///
/// Motion spec (Figma): 1 the stub glows · 2 drag the stub; it rips along the
/// perforation at ~40% (rigid haptic) · 3 warm light leaks from the tear and the
/// pass sinks · 4 the card rises (spring 0.5 / damping 0.9), grade label, glow
/// and "New" badge fade in · 5 Rare+ cards tilt with the phone. Skip jumps to
/// step 4. Reduce Motion: 250 ms cross-fades, no flying stub.
struct StubRevealView: View {
    let content: TicketContent
    let onBack: (() -> Void)?
    let onDone: () -> Void

    enum Phase: Int, Comparable {
        case sealed, torn, rising, revealed
        static func < (l: Self, r: Self) -> Bool { l.rawValue < r.rawValue }
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var phase: Phase = .sealed
    @State private var drag: CGSize = .zero
    @State private var stubFlight: CGSize = .zero
    @State private var glowPulse = false
    @State private var ripCount = 0
    @State private var showsRarityInfo = false
    @State private var tilt = TiltMotion()
    @State private var sequence: Task<Void, Never>?

    /// Drag distance (in pass points) at which the perforation gives way.
    private let ripDistance: CGFloat = 0.4 * 150

    private var tierText: String { "\(content.tier.title.uppercased()) · SCORE \(content.score.total)" }

    var body: some View {
        GeometryReader { geo in
            let passScale = min(1, (geo.size.width - 34) / BoardingPassMetrics.size.width)
            let cardWidth = min(geo.size.width - 120, (geo.size.height - 290) * AdventureCardFront.size.width / AdventureCardFront.size.height)
            let cardScale = cardWidth / AdventureCardFront.size.width

            ZStack {
                AfterTrekPalette.reveal.ignoresSafeArea()

                // Warm light leaking from the tear, then pooling under the card.
                RadialGradient(colors: [Color(hex: 0xF3D98A).opacity(0.55), Color(hex: 0xF3D98A).opacity(0)],
                               center: .center, startRadius: 0, endRadius: 200)
                    .frame(width: 420, height: 420)
                    .position(x: geo.size.width * (phase == .torn ? 0.75 : 0.5),
                              y: geo.size.height * (phase >= .rising ? 0.62 : 0.47))
                    .opacity(phase == .torn || phase == .rising ? 1 : 0)
                    .allowsHitTesting(false)

                // Rarity glow behind the revealed card.
                RadialGradient(colors: [content.tier.glow.opacity(0.55), content.tier.glow.opacity(0)],
                               center: .center, startRadius: 10, endRadius: 260)
                    .frame(width: 520, height: 620)
                    .position(x: geo.size.width / 2, y: geo.size.height * 0.45)
                    .opacity(phase == .revealed ? 1 : 0)
                    .allowsHitTesting(false)

                card(width: cardWidth, scale: cardScale, in: geo.size)
                pass(scale: passScale, in: geo.size)

                header.frame(maxHeight: .infinity, alignment: .top)
                revealedFooter(cardBottom: geo.size.height * 0.45 + cardWidth * AdventureCardFront.size.height / AdventureCardFront.size.width / 2)
            }
        }
        .preferredColorScheme(.dark)
        .sensoryFeedback(.impact(flexibility: .rigid, intensity: 1), trigger: ripCount)
        .sensoryFeedback(.success, trigger: phase == .revealed)
        .onAppear {
            withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) { glowPulse = true }
        }
        .onChange(of: phase) { _, new in
            if new == .revealed, content.tier.tiltsWithPhone, !reduceMotion { tilt.start() }
        }
        .onDisappear {
            tilt.stop()
            sequence?.cancel()
        }
        .sheet(isPresented: $showsRarityInfo) { RarityInfoSheet(score: content.score) }
    }

    // MARK: Header

    private var header: some View {
        VStack(spacing: 6) {
            HStack {
                if let onBack, phase == .sealed {
                    AfterTrekCircleButton(systemImage: "chevron.left", label: "Back to review", action: onBack)
                }
                Spacer()
                if phase < .revealed {
                    Button("Skip") { skip() }
                        .font(NewspaperFont.system(size: 16, weight: .medium))
                        .foregroundStyle(AfterTrekPalette.secondary)
                        .frame(minWidth: 60, minHeight: 44)
                }
            }
            .frame(height: 44)
            .padding(.horizontal, 16)

            if phase < .revealed {
                VStack(spacing: 6) {
                    Text("Trek complete")
                        .font(.headlineFixed(26, fallbackWeight: 700))
                        .foregroundStyle(AfterTrekPalette.text)
                        .accessibilityAddTraits(.isHeader)
                    Text(phase == .sealed
                         ? "\(content.durationText) · \(content.distanceText) · \(content.climbText). Tear off the stub of your boarding pass to reveal your Adventure Card."
                         : "\(content.durationText) · \(content.distanceText) · \(content.climbText)")
                        .font(NewspaperFont.system(size: 14))
                        .foregroundStyle(AfterTrekPalette.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                }
                .transition(.opacity)
            } else {
                HStack {
                    Text("NEW")
                        .font(NewspaperFont.system(size: 11, weight: .heavy))
                        .tracking(0.5)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12).padding(.vertical, 5)
                        .background(AfterTrekPalette.accent, in: Capsule())
                        .accessibilityLabel("New card")
                    Spacer()
                }
                .padding(.horizontal, 44)
                .padding(.top, 2)
                .transition(.opacity.combined(with: .scale(scale: 0.8, anchor: .leading)))
            }
        }
    }

    // MARK: Pass

    private func pass(scale: CGFloat, in size: CGSize) -> some View {
        let sunk = phase >= .rising
        let stubDetached = phase >= .torn
        let peel = min(1, max(0, drag.width) / ripDistance)

        return HStack(spacing: 0) {
            BoardingPassBody(content: content)
                .zIndex(0)
            BoardingPassStub(content: content, shimmer: glowPulse ? 1 : 0)
                .background {
                    RadialGradient(colors: [Color(hex: 0xF3D98A).opacity(glowPulse ? 0.5 : 0.28), .clear],
                                   center: .center, startRadius: 4, endRadius: 110)
                        .frame(width: 140, height: 240)
                        .opacity(stubDetached ? 0 : 1)
                }
                .offset(stubDetached ? stubFlight : CGSize(width: drag.width * 0.85, height: drag.height * 0.25))
                .rotationEffect(.degrees(stubDetached ? Double(stubFlight.width) / 12 : Double(peel) * 7),
                                anchor: .bottomLeading)
                .opacity(stubDetached && reduceMotion ? 0 : 1)
                .gesture(tearGesture, including: phase == .sealed ? .all : .none)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Boarding pass stub, sealed rarity window")
                .accessibilityHint("Tear off to reveal your Adventure Card")
                .accessibilityAddTraits(.isButton)
                .accessibilityAction { rip() }
                .zIndex(1)
        }
        .frame(width: BoardingPassMetrics.size.width, height: BoardingPassMetrics.size.height)
        .shadow(color: .black.opacity(0.45), radius: 16, y: 10)
        .scaleEffect(scale * (sunk ? 0.92 : 1))
        .overlay(alignment: .bottomTrailing) {
            if phase == .sealed {
                hint.offset(y: 52).transition(.opacity)
            }
        }
        .position(x: size.width / 2, y: size.height * (sunk ? 0.9 : 0.47))
        .opacity(phase == .revealed ? 0 : 1)
    }

    private var hint: some View {
        HStack(alignment: .bottom, spacing: 4) {
            Text("Pull the stub")
                .font(NewspaperFont.system(size: 13, weight: .semibold))
                .foregroundStyle(Color(hex: 0xF3D98A))
            Image("pass_hint_arrow")
                .resizable().scaledToFit()
                .frame(width: 56)
                .offset(x: glowPulse && !reduceMotion ? 6 : 0, y: -8)
        }
        .padding(.trailing, 20)
        .accessibilityHidden(true)
    }

    private var tearGesture: some Gesture {
        DragGesture(minimumDistance: 4)
            .onChanged { value in
                guard phase == .sealed else { return }
                drag = CGSize(width: max(-10, value.translation.width), height: value.translation.height)
                if drag.width >= ripDistance { rip() }
            }
            .onEnded { _ in
                guard phase == .sealed else { return }
                withAnimation(.spring(duration: 0.35, bounce: 0.4)) { drag = .zero }
            }
    }

    // MARK: Card

    private func card(width: CGFloat, scale: CGFloat, in size: CGSize) -> some View {
        let revealed = phase == .revealed
        let risen = phase >= .rising
        let finalScale = scale
        // RV/03: the card is out of the pass at ~75% size, partly overlapping it.
        let risingScale = scale * 0.72

        return AdventureCardFront(content: content, tilt: tilt.offset)
            .shadow(color: content.tier.glow.opacity(revealed ? 0.7 : 0), radius: 24)
            .scaleEffect(revealed ? finalScale : risen ? risingScale : scale * 0.4)
            .rotation3DEffect(.degrees(Double(tilt.offset.width) * 8), axis: (x: 0, y: 1, z: 0))
            .rotation3DEffect(.degrees(Double(-tilt.offset.height) * 6), axis: (x: 1, y: 0, z: 0))
            .position(x: size.width / 2,
                      y: revealed ? size.height * 0.45 : risen ? size.height * 0.36 : size.height * 0.5)
            .opacity(risen ? 1 : 0)
            .onTapGesture { if phase == .rising { skip() } }
            .accessibilityHidden(!risen)
    }

    // MARK: Footer

    private func revealedFooter(cardBottom: CGFloat) -> some View {
        VStack(spacing: 0) {
            Text(tierText)
                .font(.wyldFixed(.martianMono, size: 12, weight: 600))
                .tracking(1.2)
                .foregroundStyle(content.tier.gradeText)
                .padding(.top, 14)
                .accessibilityLabel("\(content.tier.title), score \(content.score.total) out of 100")
            Spacer(minLength: 8)
            Button("How rarity works") { showsRarityInfo = true }
                .font(NewspaperFont.system(size: 13))
                .foregroundStyle(AfterTrekPalette.secondary)
                .frame(minHeight: 44)
            Button(action: onDone) {
                Text("Done")
                    .font(NewspaperFont.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .background(AfterTrekPalette.accent, in: Capsule())
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 8)
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .padding(.top, cardBottom)
        .opacity(phase == .revealed ? 1 : 0)
        .allowsHitTesting(phase == .revealed)
    }

    // MARK: Sequence

    private func rip() {
        guard phase == .sealed else { return }
        ripCount += 1
        if reduceMotion {
            withAnimation(.easeInOut(duration: 0.25)) { phase = .revealed }
            return
        }
        withAnimation(.easeOut(duration: 0.55)) {
            phase = .torn
            stubFlight = CGSize(width: 360, height: 260)
        }
        sequence = Task {
            try? await Task.sleep(for: .milliseconds(380))
            guard !Task.isCancelled else { return }
            withAnimation(.spring(response: 0.5, dampingFraction: 0.9)) { phase = .rising }
            try? await Task.sleep(for: .milliseconds(1000))
            guard !Task.isCancelled else { return }
            withAnimation(.spring(response: 0.5, dampingFraction: 0.9)) { phase = .revealed }
        }
    }

    private func skip() {
        sequence?.cancel()
        withAnimation(reduceMotion ? .easeInOut(duration: 0.25) : .spring(response: 0.5, dampingFraction: 0.9)) {
            stubFlight = CGSize(width: 360, height: 260)
            phase = .revealed
        }
    }
}

// MARK: - Tilt

/// Device attitude → a small −1…1 offset for Rare+ cards. Stops when hidden.
@Observable
final class TiltMotion {
    private(set) var offset: CGSize = .zero
    @ObservationIgnored private let manager = CMMotionManager()

    func start() {
        guard manager.isDeviceMotionAvailable, !manager.isDeviceMotionActive else { return }
        manager.deviceMotionUpdateInterval = 1 / 30
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let self, let gravity = motion?.gravity else { return }
            let target = CGSize(width: max(-1, min(1, gravity.x * 2)),
                                height: max(-1, min(1, (gravity.y + 0.6) * 2)))
            // Light smoothing so the sheen glides rather than jitters.
            self.offset = CGSize(width: self.offset.width * 0.8 + target.width * 0.2,
                                 height: self.offset.height * 0.8 + target.height * 0.2)
        }
    }

    func stop() {
        manager.stopDeviceMotionUpdates()
        offset = .zero
    }
}

// MARK: - How rarity works

struct RarityInfoSheet: View {
    let score: RarityScore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(alignment: .firstTextBaseline) {
                        Text(score.tier.title).font(NewspaperFont.font(.title2).weight(.bold))
                        Spacer()
                        Text("\(score.total) / 100").font(NewspaperFont.font(.title3).monospacedDigit().weight(.semibold))
                    }
                    .accessibilityElement(children: .combine)
                } footer: {
                    Text("Rarity comes from your trek, not from luck. The same trek always scores the same.")
                }
                Section("Your score") {
                    ForEach(score.lines) { line in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(line.title).font(NewspaperFont.font(.body).weight(.semibold))
                                Spacer()
                                Text("\(line.points) / \(line.maximum)").monospacedDigit()
                            }
                            ProgressView(value: Double(line.points), total: Double(line.maximum))
                                .tint(WyldColor.actionPrimary)
                            Text(line.detail).font(NewspaperFont.font(.footnote)).foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 4)
                        .accessibilityElement(children: .combine)
                    }
                }
                Section("Tiers") {
                    ForEach(RarityTier.allCases, id: \.self) { tier in
                        HStack {
                            HStack(spacing: 2) {
                                ForEach(0..<5, id: \.self) { i in
                                    Image(systemName: i < tier.gems ? "diamond.fill" : "diamond")
                                        .font(NewspaperFont.system(size: 9, weight: .bold))
                                }
                            }
                            .foregroundStyle(tier.ink == RarityTier.common.ink ? Color.primary : tier.ink)
                            .accessibilityHidden(true)
                            Text(tier.title).fontWeight(tier == score.tier ? .bold : .regular)
                            Spacer()
                            Text("\(tier.range.lowerBound)–\(tier.range.upperBound)")
                                .monospacedDigit().foregroundStyle(.secondary)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityAddTraits(tier == score.tier ? .isSelected : [])
                    }
                }
            }
            .navigationTitle("How rarity works")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

import SwiftUI
import Photos

/// From "I finished — mark complete" on: 11 Review → 12–14 Reveal → 15 Adventure Card → 16–17 Wrapped.
/// This replaces the trek's navigation stack, so nothing here can go back into the active trek.
struct TrekAfterFlow: View {
    let run: TrekRun
    let onExit: (TrekFlowExit) -> Void

    @Environment(AppState.self) private var appState

    var body: some View {
        ZStack {
            if let ticket = run.earnedTicket {
                stage(ticket)
            } else {
                Color(hex: 0x141210).ignoresSafeArea()
            }
        }
        .animation(.easeInOut(duration: 0.35), value: run.stage)
        .onAppear {
            if run.earnedTicket == nil { run.earnedTicket = run.makeTicket(findings: appState.findings(of: run)) }
        }
    }

    @ViewBuilder private func stage(_ ticket: CompletedTrek) -> some View {
        Group {
            switch run.stage {
            case .review:
                TrekReviewScreen(run: run) { run.stage = .reveal }
            case .reveal:
                TrekRevealScreen(run: run, ticket: ticket,
                                 onBackToReview: { run.stage = .review },
                                 onCard: { run.revealDone = true; run.stage = .card })
            case .card:
                TrekCardScreen(ticket: ticket, onBack: { run.stage = .reveal }, onDone: { run.stage = .wrapped })
            case .wrapped, .trek:
                TrekWrappedView(ticket: ticket, onClose: {}, onPlanNext: { onExit(.planNext) },
                                onFile: { onExit(.file) })
            }
        }
        .transition(.opacity)
    }
}

// MARK: - 11 Review (TN/01)

struct TrekReviewScreen: View {
    let run: TrekRun
    let onContinue: () -> Void

    @Environment(AppState.self) private var appState
    @State private var askSkip = false
    @State private var camera: TrekCameraRequest?
    @State private var location = LocationPermission()

    private let ratings = ["Rough", "Okay", "Good", "Great", "Wow"]
    private let finds: [(image: String, label: String)] = [
        ("review-find-karvi", "Karvi"),
        ("review-find-whistling-thrush", "Whistling thrush"),
        ("review-find-blue-mormon", "Blue Mormon"),
        ("review-find-seasonal-falls", "Seasonal falls"),
    ]
    private let columns = Array(repeating: GridItem(.fixed(111), spacing: 10), count: 3)

    var body: some View {
        @Bindable var run = run
        ZStack(alignment: .top) {
            JourneyStyle.background.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(alignment: .top, spacing: 12) {
                        JourneyCircleButton(systemImage: "chevron.left", size: 40, fill: .white.opacity(0.16),
                                            label: "Back") { askSkip = true }
                        Text("How was \(run.pass.trek.name.components(separatedBy: " ").first ?? run.pass.trek.name)?")
                            .font(.playfair(28))
                            .foregroundStyle(JourneyStyle.text)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                            .padding(.top, 4)
                    }
                    .padding(.leading, 16)
                    Text("Takes 20 seconds. Helps the next person decide.")
                        .font(.system(size: 14))
                        .foregroundStyle(JourneyStyle.text.opacity(0.65))
                        .padding(.leading, 20)
                        .padding(.top, 4)

                    HStack(spacing: 6) {
                        ForEach(ratings, id: \.self) { rating in
                            Button { withAnimation(.easeOut(duration: 0.2)) { run.rating = rating } } label: {
                                Text(rating)
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundStyle(JourneyStyle.text)
                                    .frame(width: 66, height: 40)
                                    .background(run.rating == rating ? JourneyStyle.laterite : .white.opacity(0.08), in: Capsule())
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(run.rating == rating ? .isSelected : [])
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 24)

                    Text("What did you actually see?")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(JourneyStyle.text)
                        .padding(.leading, 20)
                        .padding(.top, 28)

                    LazyVGrid(columns: columns, spacing: 10) {
                        ForEach(finds, id: \.image) { find in
                            tile(id: find.image, label: find.label) {
                                Image("Journey/\(find.image)").resizable().scaledToFill()
                            }
                        }
                        ForEach(appState.findings(of: run)) { finding in
                            tile(id: finding.id.uuidString, label: finding.kind) {
                                Image(uiImage: finding.image).resizable().scaledToFill()
                            }
                        }
                        Button { camera = TrekCameraRequest(quest: nil) } label: {
                            Text("+ Something else")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(JourneyStyle.text)
                                .frame(width: 111, height: 120, alignment: .bottomLeading)
                                .padding(.leading, 8).padding(.bottom, 8)
                                .frame(width: 111, height: 120)
                                .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 14)

                    Text("\(run.selectedFinds.count) finds from your log are pre-selected. Unverified finds stay “Reported”.")
                        .font(.system(size: 12))
                        .foregroundStyle(JourneyStyle.text.opacity(0.6))
                        .padding(.horizontal, 20)
                        .padding(.top, 14)

                    TextField("", text: $run.reviewNote,
                              prompt: Text("Tell the next explorer (optional)").foregroundStyle(JourneyStyle.text.opacity(0.5)),
                              axis: .vertical)
                        .lineLimit(2...3)
                        .font(.system(size: 15))
                        .foregroundStyle(JourneyStyle.text)
                        .padding(14)
                        .frame(width: 353, alignment: .topLeading)
                        .frame(minHeight: 72, alignment: .topLeading)
                        .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .frame(maxWidth: .infinity)
                        .padding(.top, 10)
                }
                .padding(.bottom, 24)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .safeAreaInset(edge: .bottom) {
                JourneyCapsuleButton(title: "Continue", width: 353, height: 54, fill: JourneyStyle.laterite,
                                     font: .system(size: 17, weight: .semibold), action: onContinue)
                    .padding(.vertical, 8)
            }
        }
        .alert("Skip the review?", isPresented: $askSkip) {
            Button("Skip") { onContinue() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Your trek stays saved.")
        }
        .fullScreenCover(item: $camera) { request in
            TrekCaptureView(request: request, run: run, location: location) { finding in
                appState.findings.append(finding)
                run.findingIDs.append(finding.id)
                run.selectedFinds.insert(finding.id.uuidString)
                camera = nil
            }
        }
        .onAppear {
            for finding in appState.findings(of: run) { run.selectedFinds.insert(finding.id.uuidString) }
        }
    }

    private func tile<Content: View>(id: String, label: String, @ViewBuilder image: () -> Content) -> some View {
        let selected = run.selectedFinds.contains(id)
        return Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                if selected { run.selectedFinds.remove(id) } else { run.selectedFinds.insert(id) }
            }
        } label: {
            Color.clear
                .frame(width: 111, height: 120)
                .overlay { image() }
                .overlay(alignment: .bottomLeading) {
                    LinearGradient(colors: [.clear, .black.opacity(0.6)], startPoint: .center, endPoint: .bottom)
                        .overlay(alignment: .bottomLeading) {
                            Text(label).font(.system(size: 11, weight: .semibold)).foregroundStyle(.white).padding(8)
                        }
                }
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(Color(hex: 0xE3B45A), lineWidth: 2).opacity(selected ? 1 : 0))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

// MARK: - 12–14 Reveal (RV/01–04)

struct TrekRevealScreen: View {
    let run: TrekRun
    let ticket: CompletedTrek
    let onBackToReview: () -> Void
    let onCard: () -> Void

    enum Phase { case pass, rising, reveal }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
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
        .sheet(isPresented: $showsRarityInfo) { TrekRarityInfoSheet() }
    }

    // MARK: Chrome

    private var topBar: some View {
        HStack {
            JourneyCircleButton(systemImage: "chevron.left", size: 40, fill: .white.opacity(0.16), label: "Back") { back() }
            Spacer()
            Button("Skip", action: onCard)
                .font(.system(size: 17))
                .foregroundStyle(JourneyStyle.text)
                .frame(minWidth: 44, minHeight: 44)
        }
        .padding(.horizontal, 16)
    }

    private var titleBlock: some View {
        VStack(spacing: 8) {
            Text("Trek complete").font(.playfair(26)).foregroundStyle(JourneyStyle.text)
            if phase == .pass {
                Text("\(ticket.duration) · \(ticket.distance)\(ticket.climb.map { " · \($0)" } ?? ""). Tear off the stub of your boarding pass to reveal your Adventure Card.")
                    .font(.system(size: 14))
                    .foregroundStyle(JourneyStyle.text.opacity(0.65))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
            }
        }
        .padding(.top, JourneyStyle.y(100))
    }

    // MARK: Pass + stub

    @ViewBuilder private var passArt: some View {
        if let image = run.pass.detailImage {
            Image(image).resizable()
        } else {
            BoardingPassView(scheduled: run.pass)
        }
    }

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
                .accessibilityLabel("Boarding pass stub")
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

    /// Sealed window on the stub: "READY · TEAR TO REVEAL".
    private var readyWindow: some View {
        VStack(spacing: 2) {
            Image(systemName: "sparkle").font(.system(size: 12, weight: .bold))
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

    private var pullHint: some View {
        HStack(alignment: .top, spacing: 4) {
            Text("Pull the stub").font(.system(size: 13, weight: .semibold)).foregroundStyle(TrekColor.gold)
            Image(systemName: "arrow.turn.up.right").font(.system(size: 18, weight: .medium)).foregroundStyle(TrekColor.gold)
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

    // MARK: Ticket

    private var ticketView: some View {
        let width: CGFloat = phase == .reveal ? 240 : 168
        let top: CGFloat = phase == .reveal ? JourneyStyle.y(195) : JourneyStyle.y(135)
        return Image(ticket.ticketImage)
            .resizable()
            .frame(width: width, height: width * 2)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .rarityGlow(ticket.rarity, strength: phase == .reveal ? (glowPulse ? 1.6 : 1) : 0.6)
            .shadow(color: TrekColor.gold.opacity(phase == .rising ? 0.35 : 0), radius: 50, y: 20)
            .scaleEffect(ticketUp ? 1 : 0.6)
            .offset(y: ticketUp ? 0 : 300)
            .opacity(ticketUp ? 1 : 0)
            .frame(maxWidth: .infinity)
            .padding(.top, top)
            .accessibilityLabel("\(ticket.name) Adventure Card, \(ticket.rarity.rawValue)")
    }

    private var revealDetails: some View {
        VStack(spacing: 0) {
            HStack {
                Text("NEW")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10).frame(height: 24)
                    .background(JourneyStyle.laterite, in: Capsule())
                Spacer()
            }
            .padding(.leading, 64)
            .padding(.top, JourneyStyle.y(98))
            Spacer()
            Text("\(ticket.rarity.rawValue.uppercased()) · SCORE 48")
                .font(.martian(12))
                .foregroundStyle(ticket.rarity == .rare ? Color(hex: 0x6EA8FF) : ticket.rarity.color)
            Button("How rarity works") { showsRarityInfo = true }
                .font(.system(size: 12))
                .foregroundStyle(JourneyStyle.text.opacity(0.55))
                .padding(.top, 22)
            JourneyCapsuleButton(title: "View your card", width: 353, height: 54, fill: JourneyStyle.laterite,
                                 font: .system(size: 17, weight: .semibold), action: onCard)
                .padding(.top, 16)
                .padding(.bottom, 8)
        }
    }

    // MARK: Behaviour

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

    /// ‹ goes back one step: rarity reveal → torn pass (start again), pass → review.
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

/// "How rarity works" — small sheet listing the tiers.
struct TrekRarityInfoSheet: View {
    @Environment(\.dismiss) private var dismiss
    private let tiers: [(Rarity, String)] = [
        (.common, "Most treks on a well-known trail."),
        (.uncommon, "Off-peak timing or a quieter route."),
        (.rare, "Verified finds or a hard-to-time season."),
        (.epic, "Several rare finds on one trek."),
        (.legendary, "Something almost nobody has logged."),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("How rarity works").font(.system(size: 20, weight: .bold))
                Spacer()
                Button("Done") { dismiss() }.fontWeight(.semibold)
            }
            ForEach(tiers, id: \.0) { tier, line in
                HStack(spacing: 12) {
                    Image(systemName: "diamond.fill").foregroundStyle(tier.color).shadow(color: tier.color, radius: 4)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(tier.rawValue).font(.system(size: 15, weight: .semibold))
                        Text(line).font(.system(size: 13)).foregroundStyle(.secondary)
                    }
                }
            }
            Text("Score combines distance, climb, finds and quests (sample).")
                .font(.system(size: 12)).foregroundStyle(.secondary)
        }
        .padding(24)
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
    }
}

// MARK: - 15 Adventure Card (AC/01)

struct TrekCardScreen: View {
    let ticket: CompletedTrek
    let onBack: () -> Void
    let onDone: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var turned = false
    @State private var savedToast = false
    @State private var toastText = "Saved to Photos"

    var body: some View {
        ZStack(alignment: .top) {
            Color(hex: 0x141210).ignoresSafeArea()
            VStack(spacing: 0) {
                ZStack {
                    Text("Adventure Card").font(.system(size: 17, weight: .semibold)).foregroundStyle(JourneyStyle.text)
                    HStack {
                        Button(action: onBack) {
                            Image(systemName: "chevron.left").font(.system(size: 20, weight: .medium))
                                .foregroundStyle(JourneyStyle.text)
                                .frame(width: 44, height: 44)
                        }
                        .accessibilityLabel("Back")
                        Spacer()
                        Button("Done", action: onDone)
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(Color(hex: 0xE58C54))
                            .frame(minHeight: 44)
                    }
                }
                .padding(.horizontal, 12)

                FlipTicket(ticket: ticket, turned: turned, reduceMotion: reduceMotion)
                    .frame(width: 280, height: turned ? 622 : 560)
                    .rarityGlow(ticket.rarity)
                    .padding(.top, 20)
                    .onTapGesture {
                        guard ticket.backImage != nil else { return }
                        withAnimation(reduceMotion ? .easeInOut(duration: 0.25) : .easeInOut(duration: 0.6)) { turned.toggle() }
                    }
                    .accessibilityAddTraits(.isButton)
                    .accessibilityHint(ticket.backImage == nil ? "" : "Flips the card")
                if ticket.backImage != nil {
                    Text("Tap the card to flip it")
                        .font(.system(size: 12))
                        .foregroundStyle(JourneyStyle.text.opacity(0.55))
                        .padding(.top, 14)
                }
                Spacer(minLength: 8)
                JourneyCapsuleButton(title: "Save card to Photos", systemImage: "arrow.down.to.line", width: 353, height: 52,
                                     fill: JourneyStyle.laterite, font: .system(size: 17, weight: .semibold), action: save)
                    .padding(.bottom, 8)
            }

            if savedToast {
                Text(toastText)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(JourneyStyle.ink)
                    .padding(.horizontal, 20)
                    .frame(minWidth: 200, minHeight: 40)
                    .background(JourneyStyle.text, in: Capsule())
                    .frame(maxHeight: .infinity, alignment: .bottom)
                    .padding(.bottom, 80)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
        }
        .sensoryFeedback(.success, trigger: savedToast)
    }

    /// Writes the visible face of the ticket to Photos (NSPhotoLibraryAddUsageDescription).
    /// Asks for add-only access first, so the toast only says "Saved" when it really was.
    private func save() {
        let name = turned ? (ticket.backImage ?? ticket.ticketImage) : ticket.ticketImage
        guard let image = UIImage(named: name) else { return }
        Task {
            let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
            if status == .authorized || status == .limited {
                UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil)
                toastText = "Saved to Photos"
            } else {
                toastText = "Allow Photos access in Settings to save"
            }
            withAnimation(.easeOut(duration: 0.25)) { savedToast = true }
            try? await Task.sleep(for: .seconds(2))
            withAnimation(.easeIn(duration: 0.3)) { savedToast = false }
        }
    }
}

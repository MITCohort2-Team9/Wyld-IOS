import SwiftUI

// A My Journey stack (Scheduled, Saved or Completed): a centred card stack.
// Swipe the front card left or right to send it to the back; tap a ticket to flip it, tap a pass to open it.
struct JourneyDeckView: View {
    let cards: [DeckCard]
    let emptyText: String
    // Card id to bring to the front as soon as the stack appears (grid tile or Atlas)
    @Binding var openRequest: String?
    // Called when a different card comes to the front
    var onFront: ((DeckCard) -> Void)? = nil
    // Tap on the front pass (tickets flip instead)
    var onActivate: ((DeckCard) -> Void)? = nil

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var model = JourneyDeckViewModel()

    var body: some View {
        Group {
            if cards.isEmpty {
                JourneyEmptyState(text: emptyText)
            } else {
                GeometryReader { geo in
                    stack(in: geo.size)
                }
            }
        }
        .onAppear { model.update(cards: cards) }
        .onChange(of: cards.map(\.id)) { model.update(cards: cards) }
        .onChange(of: model.frontIndex, initial: true) {
            if let front = model.frontCard { onFront?(front) }
        }
        .task(id: openRequest) { await handleOpenRequest() }
        .sensoryFeedback(.selection, trigger: model.frontIndex)
        .sensoryFeedback(.impact(flexibility: .soft), trigger: model.flipCount)
        #if DEBUG
        .task { await runDebugDemo() }
        #endif
    }

    #if DEBUG
    // `-wyldQuery demo|back`: swipes to the next card, flips it and flips it back, or stops flipped.
    private func runDebugDemo() async {
        guard let q = DebugLaunch.query, ["demo", "back"].contains(q) else { return }
        try? await Task.sleep(for: .seconds(2))
        let pause = Duration.seconds(1.4)
        if q == "demo" {
            model.move(by: 1, reduceMotion: reduceMotion)
            try? await Task.sleep(for: pause)
        }
        guard model.frontCard?.hasBack == true else { return }
        model.flip(reduceMotion: reduceMotion)
        guard q != "back" else { return }
        try? await Task.sleep(for: pause)
        model.flip(reduceMotion: reduceMotion)
    }
    #endif

    // The cards, centred in the area, with the swipe on the whole stack
    private func stack(in size: CGSize) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(model.cards.indices, id: \.self) { i in
                if model.depth(of: i) <= model.shownBehind + 1 {
                    cardView(i, size: size)
                }
            }
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
        .mask { fadeMask(enabled: model.spreads) }
        .contentShape(Rectangle())
        .gesture(swipeGesture(width: size.width))
    }

    // Pass decks fade out over the bottom 96 pt; the ticket deck isn't masked
    private func fadeMask(enabled: Bool) -> some View {
        VStack(spacing: 0) {
            Rectangle()
            LinearGradient(colors: [.black, enabled ? .clear : .black], startPoint: .top, endPoint: .bottom)
                .frame(height: JourneyDeckViewModel.fade)
        }
        .padding(.horizontal, -60)
        .padding(.top, -60)
    }

    // One card with its pose applied (transform and opacity only)
    private func cardView(_ i: Int, size: CGSize) -> some View {
        let card = model.cards[i]
        let isFront = model.depth(of: i) == 0
        let pose = model.pose(for: i, in: size, reduceMotion: reduceMotion)
        let width = model.spreads ? size.width - 24 : JourneyDeckViewModel.cardWidth(aspect: card.aspect, in: size)
        let height = width * card.aspect
        let angle = isFront ? model.flipAngle : 0
        return face(card, width: width, flipAngle: angle)
            .frame(width: width, height: height)
            .modifier(FlipEffect(angle: angle, rotates: !reduceMotion))
            .scaleEffect(pose.scale, anchor: .top)
            .rotationEffect(.degrees(pose.rotation), anchor: .bottom)
            .position(x: size.width / 2 + pose.x, y: pose.y + height / 2)
            .opacity(pose.opacity)
            .zIndex(pose.zIndex)
            .onTapGesture { if isFront { activateFront() } }
            .allowsHitTesting(isFront)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isButton)
            .accessibilityHidden(!isFront)
            .accessibilityHint(card.hasBack ? "Double-tap to flip. Swipe up or down to change card."
                                            : "Double-tap to open. Swipe up or down to change card.")
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: model.move(by: 1, reduceMotion: reduceMotion)
                case .decrement: model.move(by: -1, reduceMotion: reduceMotion)
                @unknown default: break
                }
            }
    }

    // The artwork for a card at the given width
    @ViewBuilder
    private func face(_ card: DeckCard, width: CGFloat, flipAngle: Double) -> some View {
        switch card {
        case .ticket(let ticket):
            TicketCanvas(scale: width / CompletedTicketView.size.width) {
                CompletedTicketView(ticket: ticket, flipAngle: flipAngle, rotates: !reduceMotion)
            }
            .shadow(color: .black.opacity(0.18), radius: 18, y: 10)
        case .scheduled(let pass):
            ScheduledPassFace(pass: pass)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .shadow(color: .black.opacity(0.35), radius: 14, y: 6)
        case .saved(let saved):
            SavedPassFace(saved: saved)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .shadow(color: .black.opacity(0.35), radius: 14, y: 6)
        }
    }

    // Horizontal swipe: the front card follows the finger and goes to the back past the threshold
    private func swipeGesture(width: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 10)
            .onChanged { value in
                guard abs(value.translation.width) > abs(value.translation.height) || model.dragX != 0 else { return }
                model.dragChanged(value.translation.width)
            }
            .onEnded { value in
                guard model.dragX != 0 else { return }
                model.dragEnded(predicted: value.predictedEndTranslation.width, width: width, reduceMotion: reduceMotion)
            }
    }

    // Tap on the front card: tickets flip, passes open their screen
    private func activateFront() {
        guard let card = model.frontCard else { return }
        if card.hasBack {
            model.flip(reduceMotion: reduceMotion)
        } else {
            onActivate?(card)
        }
    }

    // Brings the requested card to the front once the stack is on screen
    private func handleOpenRequest() async {
        guard let id = openRequest else { return }
        try? await Task.sleep(for: .milliseconds(120))
        if let index = model.cards.firstIndex(where: { $0.id == id }) {
            model.bringToFront(index, reduceMotion: reduceMotion)
        }
        openRequest = nil
    }
}

// Turns the front card over: Y rotation plus the small scale dip at edge-on
private struct FlipEffect: ViewModifier, Animatable {
    var angle: Double
    let rotates: Bool

    var animatableData: Double {
        get { angle }
        set { angle = newValue }
    }

    func body(content: Content) -> some View {
        content
            .scaleEffect(rotates ? 1 - 0.04 * sin(angle * .pi / 180) : 1)
            .rotation3DEffect(.degrees(rotates ? angle : 0), axis: (x: 0, y: 1, z: 0), perspective: 0.5)
    }
}

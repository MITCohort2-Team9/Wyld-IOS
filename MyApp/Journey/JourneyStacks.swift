import SwiftUI

// MARK: - Pass stacks (Scheduled MJ/01, Saved MJ/02)

/// One card position in a pass stack, in points below the top of the stack area (Figma y − 150).
struct StackSlot: Equatable {
    let width: CGFloat
    let height: CGFloat
    let y: CGFloat

    static let front = StackSlot(width: 345, height: 176, y: 114)
    /// Scheduled: one card behind the front.
    static let scheduledPair = [StackSlot(width: 321, height: 164, y: 30), front]
    /// Saved (and any stack of three or more): two cards behind the front.
    static let triple = [StackSlot(width: 311, height: 158, y: 30), StackSlot(width: 328, height: 167, y: 106),
                         StackSlot(width: 345, height: 176, y: 182)]

    static func scheduled(count: Int) -> [StackSlot] {
        switch count {
        case 0, 1: [front]
        case 2: scheduledPair
        default: triple
        }
    }

    static func saved(count: Int) -> [StackSlot] {
        switch count {
        case 0, 1: [triple[2]]
        case 2: Array(triple.suffix(2))
        default: triple
        }
    }
}

/// Peek stack of passes: newest at the front, tap a back card to bring it forward,
/// drag up/down to browse, tap the front card to open it.
struct PassStack<Card: Identifiable, Face: View>: View where Card.ID: Hashable {
    let cards: [Card]                     // oldest first
    let slots: (Int) -> [StackSlot]
    let caption: (Card) -> String
    let face: (Card, _ isFront: Bool) -> Face
    let onOpen: (Card) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var order: [Card.ID] = []

    /// Saved display order (front = last), with new cards added at the front.
    private var displayOrder: [Card.ID] {
        let ids = cards.map(\.id)
        var kept = order.filter(ids.contains)
        kept += ids.filter { !kept.contains($0) }
        return kept
    }

    private var visible: [Card] {
        let lookup = Dictionary(uniqueKeysWithValues: cards.map { ($0.id, $0) })
        return displayOrder.suffix(3).compactMap { lookup[$0] }
    }

    private var bring: Animation { reduceMotion ? .easeOut(duration: 0.25) : .spring(duration: 0.45, bounce: 0.15) }

    var body: some View {
        let shown = visible
        let positions = slots(shown.count)
        ZStack(alignment: .top) {
            ForEach(Array(shown.enumerated()), id: \.element.id) { i, card in
                let slot = positions[min(i, positions.count - 1)]
                let isFront = i == shown.count - 1
                face(card, isFront)
                    .frame(width: slot.width, height: slot.height)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .shadow(color: .black.opacity(0.45), radius: 18, y: 8)
                    .padding(.top, slot.y)
                    .zIndex(Double(i))
                    .onTapGesture { isFront ? onOpen(card) : bringToFront(card.id) }
                    .accessibilityElement(children: .contain)
                    .accessibilityAddTraits(.isButton)
                    .accessibilityHint(isFront ? "Opens this pass" : "Brings this pass to the front")
            }

            if let front = shown.last, let slot = positions.last {
                Text(caption(front))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(JourneyStyle.text.opacity(0.75))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, (393 - slot.width) / 2)
                    .padding(.top, slot.y + slot.height + 16)
                    .id(front.id)
                    .transition(.opacity)
            }
        }
        .frame(width: 393)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 20).onEnded { value in
                guard abs(value.translation.height) > 40, shown.count > 1 else { return }
                withAnimation(bring) {
                    var ids = displayOrder
                    if value.translation.height > 0 {
                        ids.insert(ids.removeLast(), at: 0)        // front goes to the back
                    } else {
                        ids.append(ids.removeFirst())              // backmost comes forward
                    }
                    order = ids
                }
            }
        )
        .sensoryFeedback(.selection, trigger: shown.last?.id)
        .onAppear { order = displayOrder }
        .onChange(of: cards.map(\.id)) { order = displayOrder }
    }

    private func bringToFront(_ id: Card.ID) {
        withAnimation(bring) {
            var ids = displayOrder
            ids.removeAll { $0 == id }
            ids.append(id)
            order = ids
        }
    }
}

struct ScheduledStack: View {
    let passes: [TrekPlan]
    let onOpen: (TrekPlan) -> Void

    var body: some View {
        if passes.isEmpty {
            JourneyEmptyState(text: "No treks scheduled yet. Pick a day from Discover or Saved.")
        } else {
            PassStack(cards: passes, slots: StackSlot.scheduled(count:), caption: caption, face: { pass, _ in
                ScheduledPassFace(pass: pass)
            }, onOpen: onOpen)
        }
    }

    private func caption(_ pass: TrekPlan) -> String {
        let soonest = passes.min { $0.date < $1.date }?.id == pass.id
        return (soonest ? "Next up · " : "") + "\(pass.date.journeyDay) · \(pass.meetPoint)"
    }
}

struct SavedStack: View {
    let saved: [SavedTrek]
    let onPickDay: (SavedTrek) -> Void

    var body: some View {
        if saved.isEmpty {
            JourneyEmptyState(text: "Nothing saved yet. Tap the heart on a Discover card to keep it here.")
        } else {
            PassStack(cards: saved, slots: StackSlot.saved(count:), caption: \.caption, face: { item, isFront in
                SavedPassFace(saved: item)
                    .overlay(alignment: .topLeading) {
                        if isFront {
                            // The "Pick a day" pill is part of the artwork; this makes it a real button.
                            GeometryReader { geo in
                                Button { onPickDay(item) } label: { Color.clear }
                                    .frame(width: geo.size.width * 0.25, height: geo.size.height * 0.16)
                                    .offset(x: geo.size.width * 0.12, y: geo.size.height * 0.75)
                                    .accessibilityLabel("Pick a day")
                            }
                        }
                    }
            }, onOpen: onPickDay)
        }
    }
}

struct JourneyEmptyState: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.system(size: 15))
            .foregroundStyle(JourneyStyle.text.opacity(0.6))
            .multilineTextAlignment(.center)
            .padding(.horizontal, 48)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Pass faces

struct ScheduledPassFace: View {
    let pass: TrekPlan
    var body: some View {
        if let image = pass.stackImage {
            Image(image).resizable()
                .accessibilityLabel("\(pass.trek.name) boarding pass")
        } else {
            // Passes scheduled in the app: the drawn Discover pass, scaled into the card.
            GeometryReader { geo in
                BoardingPassView(scheduled: pass)
                    .frame(width: 345)
                    .scaleEffect(geo.size.width / 345)
                    .frame(width: geo.size.width, height: geo.size.height)
            }
            .background(Color(hex: pass.trek.pass.paper))
        }
    }
}

struct SavedPassFace: View {
    let saved: SavedTrek
    var body: some View {
        if let image = saved.image {
            Image(image).resizable()
                .accessibilityLabel("\(saved.trek.name), saved")
        } else {
            let trek = saved.trek
            HStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 8) {
                    TrekPhotoView(imageName: trek.photo.imageNames[0])
                        .overlay(alignment: .topLeading) {
                            Text("PNQ → \(trek.pass.code)")
                                .font(.system(size: 22, weight: .heavy))
                                .foregroundStyle(.white)
                                .padding(10)
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                    HStack {
                        Text("Pick a day")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 12).frame(height: 26)
                            .background(JourneyStyle.forest, in: Capsule())
                        Text("Kept since \(saved.savedOn.formatted(.dateTime.day().month(.abbreviated)))")
                            .font(.system(size: 11))
                            .foregroundStyle(JourneyStyle.ink.opacity(0.6))
                    }
                }
                .padding(10)
                Text("No date yet")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white)
                    .rotationEffect(.degrees(-90))
                    .fixedSize()
                    .frame(width: 44)
                    .frame(maxHeight: .infinity)
                    .background(JourneyStyle.forest)
            }
            .background(Color(hex: trek.pass.paper))
        }
    }
}

// MARK: - Pass grid (Scheduled / Saved in grid mode)

enum PassGridItem: Identifiable {
    case scheduled(TrekPlan)
    case saved(SavedTrek)

    var id: String {
        switch self {
        case .scheduled(let p): p.id.uuidString
        case .saved(let s): s.id
        }
    }
}

struct PassGrid: View {
    let items: [PassGridItem]
    let onTap: (PassGridItem) -> Void

    var body: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 16) {
                ForEach(items) { item in
                    Button { onTap(item) } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            face(item)
                                .aspectRatio(1.96, contentMode: .fit)
                                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                                .shadow(color: .black.opacity(0.45), radius: 10, y: 4)
                            Text(label(item))
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(JourneyStyle.text.opacity(0.75))
                                .lineLimit(1)
                        }
                    }
                    .buttonStyle(PressScaleStyle())
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
            .padding(.bottom, 120)
        }
        .scrollIndicators(.hidden)
    }

    @ViewBuilder private func face(_ item: PassGridItem) -> some View {
        switch item {
        case .scheduled(let p): ScheduledPassFace(pass: p)
        case .saved(let s): SavedPassFace(saved: s)
        }
    }

    private func label(_ item: PassGridItem) -> String {
        switch item {
        case .scheduled(let p): "\(p.trek.name) · \(p.date.formatted(.dateTime.day().month(.abbreviated)))"
        case .saved(let s): s.trek.name
        }
    }
}

// MARK: - Completed stack (MJ/03) and grid (MJ/05)

struct CompletedTicketImage: View {
    let ticket: CompletedTrek
    var cornerRadius: CGFloat = 10

    var body: some View {
        if ticket.isPartial {
            // Partial treks don't earn an Adventure Card: a plain stub instead of the art.
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(Color(hex: 0x2A2520))
                .overlay(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(style: StrokeStyle(lineWidth: 1.5, dash: [6, 5])).foregroundStyle(JourneyStyle.text.opacity(0.35)))
                .overlay(alignment: .top) {
                    VStack(spacing: 6) {
                        Text("PARTIAL TREK").font(.martian(11, semibold: true)).foregroundStyle(JourneyStyle.text.opacity(0.7))
                        Text(ticket.name.uppercased()).font(.playfair(22)).foregroundStyle(JourneyStyle.text)
                            .multilineTextAlignment(.center).minimumScaleFactor(0.6)
                        Text(ticket.date).font(.martian(11)).foregroundStyle(JourneyStyle.text.opacity(0.6))
                    }
                    .padding(.horizontal, 12)
                    .padding(.top, 20)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(ticket.name), partial trek")
        } else {
            Image(ticket.ticketImage)
                .resizable()
                .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                .accessibilityLabel("\(ticket.name) ticket, \(ticket.rarity.rawValue)")
        }
    }
}

/// ST/01: a newly filed ticket drops onto the front of the stack (y −500 → 0, rotation −6° → 0).
private struct DropInModifier: ViewModifier {
    let active: Bool
    func body(content: Content) -> some View {
        content
            .offset(y: active ? -500 : 0)
            .rotationEffect(.degrees(active ? -6 : 0))
    }
}

extension AnyTransition {
    static var ticketDropIn: AnyTransition {
        .asymmetric(insertion: .modifier(active: DropInModifier(active: true), identity: DropInModifier(active: false)),
                    removal: .opacity)
    }
}

/// Five tall tickets, newest at the bottom/front, older ones peeking above. Scrolls vertically.
struct CompletedStack: View {
    let tickets: [CompletedTrek]   // oldest first
    let lifted: CompletedTrek?
    let namespace: Namespace.ID
    /// Ticket that plays the drop-in when it is added (FILE TO MY JOURNEY).
    var droppingID: String? = nil
    let onTap: (CompletedTrek) -> Void

    var body: some View {
        // The five newest fill the five slots; when one is added the others shift back one slot.
        let shown = Array(tickets.suffix(5))
        let n = shown.count
        ScrollView {
            ZStack(alignment: .top) {
                ForEach(Array(shown.enumerated()), id: \.element.id) { i, ticket in
                    let depth = CGFloat(n - 1 - i)
                    let w = 300 - 9 * depth, h = 600 - 18 * depth
                    let y = 74 * CGFloat(i)
                    Group {
                        if lifted?.id == ticket.id {
                            Color.clear.frame(width: w, height: h)
                        } else {
                            CompletedTicketImage(ticket: ticket)
                                .overlay(Color.black.opacity(0.07 * depth).clipShape(RoundedRectangle(cornerRadius: 10)))
                                .frame(width: w, height: h)
                                .matchedGeometryEffect(id: ticket.id, in: namespace)
                                .shadow(color: .black.opacity(0.45), radius: 18, y: 8)
                                .rarityGlow(ticket.rarity, strength: 0.6)
                                .onTapGesture { onTap(ticket) }
                                .accessibilityAddTraits(.isButton)
                                .accessibilityHint("Lifts the ticket")
                        }
                    }
                    .padding(.top, y)
                    .zIndex(Double(i))
                    .transition(ticket.id == droppingID ? .ticketDropIn : .opacity)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 8)
            .padding(.bottom, 150)
        }
        .scrollIndicators(.hidden)
        .opacity(lifted == nil ? 1 : 0.28)
    }
}

struct TicketGrid: View {
    let tickets: [CompletedTrek]   // newest first
    let lifted: CompletedTrek?
    let namespace: Namespace.ID
    let onTap: (CompletedTrek) -> Void

    var body: some View {
        ScrollView {
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(111), spacing: 10), count: 3), spacing: 10) {
                ForEach(tickets) { ticket in
                    VStack(spacing: 6) {
                        if lifted?.id == ticket.id {
                            Color.clear.frame(width: 111, height: 247)
                        } else {
                            CompletedTicketImage(ticket: ticket, cornerRadius: 4)
                                .frame(width: 111, height: 247)
                                .matchedGeometryEffect(id: ticket.id, in: namespace)
                                .rarityGlow(ticket.rarity, strength: 0.5)
                                .onTapGesture { onTap(ticket) }
                                .accessibilityLabel("\(ticket.name) ticket")
                                .accessibilityAddTraits(.isButton)
                        }
                        Text(ticket.name)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(JourneyStyle.text.opacity(0.8))
                            .lineLimit(1)
                    }
                }
            }
            .padding(.top, 20)
            .padding(.bottom, 120)
        }
        .scrollIndicators(.hidden)
        .opacity(lifted == nil ? 1 : 0.28)
    }
}

// MARK: - Lifted ticket (MJ/04) and turned over (MJ/04b)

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

    private func setTurned(_ value: Bool) {
        withAnimation(flip) { turned = value }
    }
}

/// Glow under the lifted ticket: rarity colour on the front, blue on the back.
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

/// Front/back ticket that flips around Y; the face swaps at 90°.
struct FlipTicket: View {
    let ticket: CompletedTrek
    let turned: Bool
    let reduceMotion: Bool

    var body: some View {
        let angle: Double = reduceMotion ? 0 : (turned ? 180 : 0)
        ZStack {
            CompletedTicketImage(ticket: ticket)
                .modifier(FaceVisibility(angle: angle, isFront: true, crossfadeTurned: reduceMotion ? turned : nil))
            if let back = ticket.backImage {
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

private struct FaceVisibility: ViewModifier, Animatable {
    var angle: Double
    let isFront: Bool
    /// Reduce Motion: plain crossfade on the turned state instead of the 90° swap.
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

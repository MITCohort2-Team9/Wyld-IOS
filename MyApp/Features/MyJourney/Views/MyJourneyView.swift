import SwiftUI

// The My Journey tab (Figma MJ/01–05): Scheduled, Saved and Completed as stacks or a grid.
// It owns the tab's navigation and every sheet opened from it, so nothing is opened twice.
struct MyJourneyView: View {
    @Environment(AppState.self) private var appState
    @Environment(AppEnvironment.self) private var trekEnv
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    // Pushed screens and stack/grid layout.
    @State private var model = MyJourneyViewModel()
    // Card to open when the deck appears (grid tile or Atlas).
    @State private var openRequest: String?
    // Full-screen covers and sheets opened from this tab.
    @State private var wrapped: CompletedTrek?
    @State private var showRecap = false
    @State private var scheduling: SavedTrek?
    // A pass scheduled in the sheet waits here until the sheet has closed, then shows as issued.
    @State private var pendingIssue: TrekPlan?
    @State private var issued: TrekPlan?
    // Profile opened from the avatar.
    @State private var showProfile = false
    @Namespace private var segmentThumb

    var body: some View {
        @Bindable var appState = appState
        NavigationStack(path: $model.path) {
            root
                .toolbar(.hidden, for: .navigationBar)
                .toolbar(tabBarVisible ? .visible : .hidden, for: .tabBar)
                .navigationDestination(for: JourneyRoute.self, destination: destination)
                .navigationDestination(isPresented: $showProfile) { ProfileView() }
        }
        .sheet(item: $scheduling, onDismiss: {
            if let pendingIssue { issued = pendingIssue; self.pendingIssue = nil }
        }) { saved in
            ScheduleSheet(trek: saved.trek, initialRoute: 0) { pass in
                appState.schedule(pass)
                pendingIssue = pass
                scheduling = nil
            }
        }
        .fullScreenCover(item: $issued) { pass in
            PassIssuedView(scheduled: pass, onClose: showScheduled, onViewInJourney: showScheduled)
        }
        .fullScreenCover(item: $wrapped) { ticket in
            TrekWrappedView(ticket: ticket) {
                wrapped = nil
            } onPlanNext: {
                wrapped = nil
                appState.tab = .discover
            }
        }
        .fullScreenCover(isPresented: $showRecap) {
            SeasonRecapView(tickets: appState.completed)
        }
        .onChange(of: appState.journeySegment) { frontID = nil }
        #if DEBUG
        .fullScreenCover(isPresented: Binding(get: { debugRun != nil }, set: { if !$0 { debugRun = nil } })) {
            if let debugRun { TrekFlowView(run: debugRun) { _ in self.debugRun = nil } }
        }
        #endif
        #if DEBUG
        .onAppear {
            if DebugLaunch.is("journeyProfile") { showProfile = true }
            if DebugLaunch.is("atlas") { DebugNatureSeed.seedIfAsked(trekEnv); model.push(.atlas) }
            if DebugLaunch.is("wrapNoticed") { wrapped = appState.completed.last }
            if DebugLaunch.is("activeTrek"), let id = DebugLaunch.query {
                let trek = Trek.byID(id)
                debugRun = TrekRun(pass: TrekPlan(trek: trek, route: trek.facts.routeName, date: .now, startTime: "7:00 AM",
                                                  meetPoint: trek.facts.meetPoint, crewLabel: "Just you", serial: 99))
            }
        }
        #endif
    }

    // Frosted chip behind the header buttons and controls (the page is light).
    static let chip = Color.white.opacity(0.7)
    // Which card is at the front of the stack on show (the backdrop follows it).
    @State private var frontID: String?
    #if DEBUG
    // `-wyldScreen activeTrek -wyldQuery <trek id>`: opens the Active Trek map for that trek.
    @State private var debugRun: TrekRun?
    #endif

    // Photo of the trek at the front of the current segment.
    private var frontPhoto: String {
        let trekID: String? = switch appState.journeySegment {
        case .scheduled: frontID.flatMap { id in appState.scheduled.first { $0.id.uuidString == id }?.trek.id }
            ?? appState.scheduled.min { $0.date < $1.date }?.trek.id
        case .saved: frontID.flatMap { id in appState.saved.first { $0.trek.id == id }?.trek.id } ?? appState.saved.last?.trek.id
        case .completed: frontID.flatMap { id in appState.completed.first { $0.id == id }?.id } ?? appState.completed.last?.id
        }
        return trekID.flatMap { id in Trek.all.first { $0.id == id }?.photo.imageNames[0] } ?? "Photos/visapur-fort-1"
    }

    // The tab bar shows on the decks, Atlas and Stamps; it hides on pass detail and directions.
    private var tabBarVisible: Bool { !model.pathHidesTabBar }

    // Header, controls, the deck or grid and the toast.
    private var root: some View {
        ZStack(alignment: .top) {

            VStack(spacing: 0) {
                header
                    .padding(.top, TabHeader.top)
                controls
                    .padding(.top, 12)
                content
                    .padding(.top, 2)
            }
        }
        .background { PhotoBackdrop(photoName: frontPhoto) }
        .overlay(alignment: .top) {
            if let toast = appState.toast {
                Text(toast.text)
                    .font(AppFont.system(size: 13, weight: .semibold))
                    .foregroundStyle(JourneyStyle.ink)
                    .frame(width: 240, height: 40)
                    .background(JourneyStyle.text, in: Capsule())
                    .shadow(color: .black.opacity(0.25), radius: 10, y: 4)
                    .padding(.top, JourneyStyle.y(700))
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
                    .allowsHitTesting(false)
                    .accessibilityAddTraits(.updatesFrequently)
            }
        }
        .sensoryFeedback(.success, trigger: appState.toast?.id) { _, new in new != nil }
        .overlay(alignment: .bottom) {
            if appState.journeySegment == .completed, let memory = frontCompleted {
                memoryChip(memory)
                    .padding(.bottom, 10)
                    .opacity(!model.showsGrid ? 1 : 0)
                    .allowsHitTesting(!model.showsGrid)
            } else {
                Text(hint)
                    .font(AppFont.system(size: 12))
                    .foregroundStyle(Color.wyld.textSecondary)
                    // Chip keeps the hint readable over the front card.
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Self.chip, in: Capsule())
                    .padding(.bottom, 14)
                    .opacity(!model.showsGrid ? 1 : 0)
                    .allowsHitTesting(false)
            }
        }
    }

    // The completed trek at the front of the stack (its memory opens from the chip).
    private var frontCompleted: CompletedTrek? {
        frontID.flatMap { id in appState.completed.first { $0.id == id } } ?? appState.completed.last
    }

    // Completed stack: the hint plus "Open memory" for the ticket at the front.
    private func memoryChip(_ trek: CompletedTrek) -> some View {
        HStack(spacing: 10) {
            Text("Swipe to browse · tap to flip")
                .font(AppFont.system(size: 12))
                .foregroundStyle(Color.wyld.textSecondary)
                .padding(.leading, 14)
                .accessibilityHidden(true)
            Button {
                wrapped = trek
            } label: {
                Label("Open memory", systemImage: "play.circle.fill")
                    .font(AppFont.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .frame(height: 34)
                    .background(Color.wyld.textPrimary, in: Capsule())
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Open memory of \(trek.name)")
        }
        .padding(5)
        .frame(minHeight: 44)
        .background(Self.chip, in: Capsule())
    }

    // Small hint at the bottom of the screen.
    private var hint: String {
        switch appState.journeySegment {
        case .scheduled: "Next trek at the front · swipe to browse · tap to open"
        case .saved: "Newest at the front · swipe to browse · tap to open"
        case .completed: "Newest at the front · swipe to browse · tap to flip"
        }
    }

    // "My Journey" title with Season recap (on every segment), Atlas and the profile avatar.
    private var header: some View {
        HStack(spacing: 8) {
            TabTitle(text: "My Journey")
            Spacer(minLength: 4)
            JourneyCircleButton(systemImage: "sparkle", fill: Self.chip, tint: Color.wyld.textPrimary, label: "Season recap") { showRecap = true }
            JourneyCircleButton(systemImage: "map", fill: Self.chip, tint: Color.wyld.textPrimary, label: "Atlas") { model.push(.atlas) }
            ProfileAvatarButton { showProfile = true }
        }
        .padding(.leading, TabHeader.leading)
        .padding(.trailing, 12)
    }

    // Segment control and the stack/grid toggle.
    private var controls: some View {
        HStack(spacing: 8) {
            segmentedControl
            Spacer(minLength: 0)
            layoutToggle
        }
        .padding(.leading, 20)
        .padding(.trailing, 16)
    }

    // Scheduled · Saved · Completed, with a sliding thumb.
    private var segmentedControl: some View {
        HStack(spacing: 0) {
            ForEach(JourneySegment.allCases, id: \.self) { segment in
                let selected = appState.journeySegment == segment
                Button {
                    withAnimation(reduceMotion ? .easeOut(duration: 0.25) : .spring(duration: 0.3, bounce: 0.15)) {
                        appState.journeySegment = segment
                    }
                } label: {
                    Text(segment.rawValue)
                        .font(AppFont.system(size: 13, weight: selected ? .semibold : .regular))
                        .foregroundStyle(selected ? .white : Color.wyld.textPrimary)
                        .frame(width: 96, height: 32)
                        .background {
                            if selected {
                                Capsule().fill(Color.wyld.textPrimary)
                                    .matchedGeometryEffect(id: "thumb", in: segmentThumb)
                            }
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .padding(2.5)
        .frame(width: 293, height: 36)
        .background(Self.chip, in: Capsule())
        .sensoryFeedback(.selection, trigger: appState.journeySegment)
    }

    // Stack / Grid switch.
    private var layoutToggle: some View {
        HStack(spacing: 0) {
            toggleHalf(symbol: "list.bullet", label: "Stack", selected: !model.showsGrid) { model.showsGrid = false }
            toggleHalf(symbol: "square.grid.2x2.fill", label: "Grid", selected: model.showsGrid) { model.showsGrid = true }
        }
        .frame(width: 56, height: 36)
        .background(Self.chip, in: Capsule())
    }

    // One half of the Stack / Grid switch.
    private func toggleHalf(symbol: String, label: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(.easeOut(duration: 0.25)) { action() }
        } label: {
            Image(systemName: symbol)
                .font(AppFont.system(size: 11, weight: .bold))
                .foregroundStyle(selected ? .white : Color.wyld.textPrimary)
                .frame(width: 26, height: 26)
                .background(selected ? Color.wyld.textPrimary : .clear, in: Circle())
                .frame(width: 28, height: 36)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    // The deck or grid for the selected segment.
    @ViewBuilder
    private var content: some View {
        Group {
            switch appState.journeySegment {
            case .scheduled:
                if model.showsGrid {
                    PassGrid(items: scheduledByDate.map { .scheduled($0) }, onTap: tapGridPass)
                } else {
                    // The next trek at the front.
                    deck(scheduledByDate.map { .scheduled($0) }, empty: "No treks scheduled yet. Pick a day from Discover or Saved.")
                }
            case .saved:
                if model.showsGrid {
                    PassGrid(items: appState.saved.reversed().map { .saved($0) }, onTap: tapGridPass)
                } else {
                    // The newest save at the front.
                    deck(appState.saved.reversed().map { .saved($0) }, empty: "Nothing saved yet. Tap the heart on a Discover card to keep it here.")
                }
            case .completed:
                if model.showsGrid {
                    TicketGrid(tickets: completedTickets) { open($0.id) }
                } else {
                    deck(completedTickets.map { .ticket($0) }, empty: "No completed treks yet.")
                }
            }
        }
        .id("\(appState.journeySegment.rawValue)-\(model.showsGrid)")
        .transition(.opacity.combined(with: .scale(scale: 0.98)))
        .animation(.easeOut(duration: 0.25), value: appState.journeySegment)
        .animation(.easeOut(duration: 0.25), value: model.showsGrid)
    }

    // Completed tickets, newest first.
    private var completedTickets: [TrekTicket] { model.completedTickets(from: appState.completed) }

    // The deck for one segment: an open pass leads to its screen, a ticket flips in place.
    private func deck(_ cards: [DeckCard], empty: String) -> some View {
        JourneyDeckView(cards: cards, emptyText: empty, openRequest: $openRequest,
                        onFront: { frontID = $0.id },
                        onActivate: activate)
    }

    // Tap on an open pass: a scheduled pass shows its detail, a saved one opens the Schedule sheet.
    private func activate(_ card: DeckCard) {
        switch card {
        case .scheduled(let pass): model.push(.passDetail(pass.id))
        case .saved(let saved): scheduling = saved
        case .ticket: break
        }
    }

    // Shows the deck and opens one card in it.
    private func open(_ id: String) {
        withAnimation(.easeOut(duration: 0.25)) { model.showsGrid = false }
        openRequest = id
    }

    // Scheduled treks in date order, soonest first (then by start time).
    private var scheduledByDate: [TrekPlan] {
        appState.scheduled.sorted { a, b in
            a.date == b.date ? a.startTime.minutesSinceMidnight < b.startTime.minutesSinceMidnight : a.date < b.date
        }
    }

    // Grid tap: opens that pass in the deck.
    private func tapGridPass(_ item: PassGridItem) {
        open(item.id)
    }

    // The screen for each pushed route.
    @ViewBuilder
    private func destination(_ route: JourneyRoute) -> some View {
        switch route {
        case .passDetail(let id):
            PassDetailView(passID: id) { model.push(.directions(id)) }
        case .directions(let id):
            DirectionsView(passID: id)
        case .atlas:
            AtlasView(tickets: appState.completed, onOpenCard: openFromAtlas) { model.push(.stamps) }
        case .stamps:
            StampsView { model.replaceTop(with: .atlas) }
        }
    }

    // After a pass is issued: close it and show the Scheduled stack.
    private func showScheduled() {
        issued = nil
        model.showsGrid = false
        appState.journeySegment = .scheduled
    }

    // Atlas › card: go back to Completed and open that ticket if the deck has it.
    private func openFromAtlas(_ id: String) {
        model.path.removeAll()
        model.showsGrid = false
        appState.journeySegment = .completed
        Task {
            try? await Task.sleep(for: .milliseconds(450))
            openRequest = id
        }
    }
}

#Preview {
    MyJourneyView().environment(AppState()).environment(UserProfile()).environment(AppEnvironment())
}

private extension String {
    // "6:30 AM" → 390, for ordering treks on the same day.
    var minutesSinceMidnight: Int {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "h:mm a"
        guard let d = f.date(from: self) else { return 0 }
        let c = Calendar.current.dateComponents([.hour, .minute], from: d)
        return (c.hour ?? 0) * 60 + (c.minute ?? 0)
    }
}

import SwiftUI

// The My Journey tab (Figma MJ/01–05): Scheduled, Saved and Completed as stacks or a grid.
// It owns the tab's navigation and every sheet opened from it, so nothing is opened twice.
struct MyJourneyView: View {
    @Environment(AppState.self) private var appState
    @Environment(AppEnvironment.self) private var trekEnv
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    // Pushed screens and stack/grid layout.
    @State private var model = MyJourneyViewModel()
    // The ticket lifted off the Completed stack, and whether it's turned over.
    @State private var lifted: CompletedTrek?
    @State private var turned = false
    // Full-screen covers and sheets opened from this tab.
    @State private var wrapped: CompletedTrek?
    @State private var showRecap = false
    @State private var scheduling: SavedTrek?
    // A pass scheduled in the sheet waits here until the sheet has closed, then shows as issued.
    @State private var pendingIssue: TrekPlan?
    @State private var issued: TrekPlan?
    // Profile opened from the avatar.
    @State private var showProfile = false
    @Namespace private var ticketSpace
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
                putBack()
                appState.tab = .discover
            }
        }
        .fullScreenCover(isPresented: $showRecap) {
            SeasonRecapView(tickets: appState.completed)
        }
        .onChange(of: appState.journeySegment) { putBack(animated: false); frontID = nil }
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

    // The tab bar shows on the stacks, Atlas and Stamps; it hides on pass detail, directions and a lifted ticket.
    private var tabBarVisible: Bool {
        guard lifted == nil else { return false }
        return !model.pathHidesTabBar
    }

    // Header, controls, the stack or grid, the lifted ticket and the toast.
    private var root: some View {
        ZStack(alignment: .top) {

            VStack(spacing: 0) {
                header
                    .padding(.top, TabHeader.top)
                controls
                    .padding(.top, 12)
                    .opacity(lifted == nil ? 1 : 0)
                    .allowsHitTesting(lifted == nil)
                    .accessibilityHidden(lifted != nil)
                content
                    .padding(.top, 2)
            }

            if let lifted {
                LiftedTicketOverlay(
                    ticket: lifted,
                    turned: $turned,
                    namespace: ticketSpace,
                    onPutBack: { putBack() },
                    onOpenMemory: { wrapped = lifted }
                )
                .zIndex(2)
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
            Text(hint)
                .font(AppFont.system(size: 12))
                .foregroundStyle(Color.wyld.textSecondary)
                .padding(.bottom, 14)
                // The Completed crate carries its own hint on its label.
                .opacity(lifted == nil && !model.showsGrid && appState.journeySegment != .completed ? 1 : 0)
                .allowsHitTesting(false)
        }
    }

    // Small hint at the bottom of the screen.
    private var hint: String {
        appState.journeySegment == .scheduled ? "Next trek at the front · drag to browse · tap to open"
            : "Newest at the front · drag to browse · tap to lift"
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

    // The stack or grid for the selected segment.
    @ViewBuilder
    private var content: some View {
        Group {
            switch appState.journeySegment {
            case .scheduled:
                if model.showsGrid {
                    PassGrid(items: scheduledByDate.map { .scheduled($0) }, onTap: tapGridPass)
                } else {
                    // The stack takes back-to-front order: latest date at the back, the next trek in front.
                    ScheduledStack(passes: scheduledByDate.reversed(), onFront: { frontID = $0.id.uuidString }) { model.push(.passDetail($0.id)) }
                }
            case .saved:
                if model.showsGrid {
                    PassGrid(items: appState.saved.reversed().map { .saved($0) }, onTap: tapGridPass)
                } else {
                    SavedStack(saved: appState.saved, onFront: { frontID = $0.trek.id }) { scheduling = $0 }
                }
            case .completed:
                if model.showsGrid {
                    TicketGrid(tickets: appState.completed.reversed(), lifted: lifted, namespace: ticketSpace, onTap: lift)
                } else {
                    CompletedStack(tickets: appState.completed, lifted: lifted, namespace: ticketSpace,
                                   droppingID: appState.droppingTicketID, onFront: { frontID = $0.id }, onTap: lift)
                }
            }
        }
        .id("\(appState.journeySegment.rawValue)-\(model.showsGrid)")
        .transition(.opacity.combined(with: .scale(scale: 0.98)))
        .animation(.easeOut(duration: 0.25), value: appState.journeySegment)
        .animation(.easeOut(duration: 0.25), value: model.showsGrid)
    }

    // Scheduled treks in date order, soonest first (then by start time).
    private var scheduledByDate: [TrekPlan] {
        appState.scheduled.sorted { a, b in
            a.date == b.date ? a.startTime.minutesSinceMidnight < b.startTime.minutesSinceMidnight : a.date < b.date
        }
    }

    // Grid tap: a scheduled pass opens its detail, a saved one opens the Schedule sheet.
    private func tapGridPass(_ item: PassGridItem) {
        switch item {
        case .scheduled(let pass): model.push(.passDetail(pass.id))
        case .saved(let saved): scheduling = saved
        }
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

    // Spring used to lift a ticket and put it back.
    private var liftAnimation: Animation {
        reduceMotion ? .easeOut(duration: 0.25) : .spring(duration: 0.5, bounce: 0.2)
    }

    // Lifts a ticket off the Completed stack.
    private func lift(_ ticket: CompletedTrek) {
        turned = false
        withAnimation(liftAnimation) { lifted = ticket }
    }

    // Puts the lifted ticket back on the stack.
    private func putBack(animated: Bool = true) {
        guard lifted != nil else { return }
        if animated {
            withAnimation(liftAnimation) { lifted = nil; turned = false }
        } else {
            lifted = nil; turned = false
        }
    }

    // Atlas › card: go back to Completed, then lift that ticket.
    private func openFromAtlas(_ id: String) {
        guard let ticket = appState.completed.first(where: { $0.id == id }) else { return }
        model.path.removeAll()
        model.showsGrid = false
        appState.journeySegment = .completed
        Task {
            try? await Task.sleep(for: .milliseconds(450))
            lift(ticket)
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

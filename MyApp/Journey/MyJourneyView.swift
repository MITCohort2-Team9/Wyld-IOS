import SwiftUI

/// My Journey tab (Figma MJ/01–05). Owns the tab's NavigationStack and every sheet / cover
/// reachable from it, so each screen has exactly one owner and nothing is pushed twice.
struct MyJourneyView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var path: [JourneyRoute] = []
    @State private var showsGrid = false
    @State private var lifted: CompletedTrek?
    @State private var turned = false
    @State private var wrapped: CompletedTrek?
    @State private var showRecap = false
    @State private var scheduling: SavedTrek?
    @State private var pendingIssue: TrekPlan?
    @State private var issued: TrekPlan?
    @Namespace private var ticketSpace
    @Namespace private var segmentThumb

    var body: some View {
        @Bindable var appState = appState
        NavigationStack(path: $path) {
            root
                .toolbar(.hidden, for: .navigationBar)
                .toolbar(tabBarVisible ? .visible : .hidden, for: .tabBar)
                .navigationDestination(for: JourneyRoute.self, destination: destination)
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
        .onChange(of: appState.journeySegment) { putBack(animated: false) }
    }

    /// Tab bar shows on the three stacks, Atlas and Stamps; hidden on pass detail, directions and a lifted ticket.
    private var tabBarVisible: Bool {
        guard lifted == nil else { return false }
        return !path.contains { route in
            switch route {
            case .passDetail, .directions: true
            case .atlas, .stamps: false
            }
        }
    }

    // MARK: Root

    private var root: some View {
        ZStack(alignment: .top) {
            JourneyStyle.background.ignoresSafeArea()

            VStack(spacing: 0) {
                header
                    .padding(.top, JourneyStyle.y(56) - 2)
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
        .overlay(alignment: .top) {
            if let toast = appState.toast {
                Text(toast.text)
                    .font(.system(size: 13, weight: .semibold))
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
                .font(.system(size: 12))
                .foregroundStyle(JourneyStyle.text.opacity(0.55))
                .padding(.bottom, 14)
                .opacity(lifted == nil && !showsGrid ? 1 : 0)
                .allowsHitTesting(false)
        }
    }

    private var hint: String {
        appState.journeySegment == .completed ? "Tap a ticket to lift it" : "Newest at the front · drag to browse · tap to lift"
    }

    private var header: some View {
        HStack(spacing: 8) {
            Text("My Journey")
                .font(.system(size: 34, weight: .bold))
                .foregroundStyle(JourneyStyle.text)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            if appState.journeySegment == .completed {
                JourneyCircleButton(systemImage: "sparkle", label: "Season recap") { showRecap = true }
                    .transition(.scale.combined(with: .opacity))
            }
            JourneyCircleButton(systemImage: "map", label: "Atlas") { push(.atlas) }
            JourneyCircleButton(systemImage: "square.dashed", label: "Stamps") { push(.stamps) }
        }
        .padding(.leading, 20)
        .padding(.trailing, 16)
        .animation(.easeOut(duration: 0.25), value: appState.journeySegment)
    }

    private var controls: some View {
        HStack(spacing: 8) {
            segmentedControl
            Spacer(minLength: 0)
            layoutToggle
        }
        .padding(.leading, 20)
        .padding(.trailing, 16)
    }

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
                        .font(.system(size: 13, weight: selected ? .semibold : .regular))
                        .foregroundStyle(selected ? JourneyStyle.ink : JourneyStyle.text)
                        .frame(width: 96, height: 32)
                        .background {
                            if selected {
                                Capsule().fill(JourneyStyle.text)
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
        .background(JourneyStyle.glass, in: Capsule())
        .sensoryFeedback(.selection, trigger: appState.journeySegment)
    }

    private var layoutToggle: some View {
        HStack(spacing: 0) {
            toggleHalf(symbol: "list.bullet", label: "Stack", selected: !showsGrid) { showsGrid = false }
            toggleHalf(symbol: "square.grid.2x2.fill", label: "Grid", selected: showsGrid) { showsGrid = true }
        }
        .frame(width: 56, height: 36)
        .background(JourneyStyle.glass, in: Capsule())
    }

    private func toggleHalf(symbol: String, label: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(.easeOut(duration: 0.25)) { action() }
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(selected ? JourneyStyle.ink : JourneyStyle.text)
                .frame(width: 26, height: 26)
                .background(selected ? JourneyStyle.text : .clear, in: Circle())
                .frame(width: 28, height: 36)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    // MARK: Content

    @ViewBuilder
    private var content: some View {
        Group {
            switch appState.journeySegment {
            case .scheduled:
                if showsGrid {
                    PassGrid(items: appState.scheduled.reversed().map { .scheduled($0) }, onTap: tapGridPass)
                } else {
                    ScheduledStack(passes: appState.scheduled) { push(.passDetail($0.id)) }
                }
            case .saved:
                if showsGrid {
                    PassGrid(items: appState.saved.reversed().map { .saved($0) }, onTap: tapGridPass)
                } else {
                    SavedStack(saved: appState.saved) { scheduling = $0 }
                }
            case .completed:
                if showsGrid {
                    TicketGrid(tickets: appState.completed.reversed(), lifted: lifted, namespace: ticketSpace, onTap: lift)
                } else {
                    CompletedStack(tickets: appState.completed, lifted: lifted, namespace: ticketSpace,
                                   droppingID: appState.droppingTicketID, onTap: lift)
                }
            }
        }
        .id("\(appState.journeySegment.rawValue)-\(showsGrid)")
        .transition(.opacity.combined(with: .scale(scale: 0.98)))
        .animation(.easeOut(duration: 0.25), value: appState.journeySegment)
        .animation(.easeOut(duration: 0.25), value: showsGrid)
    }

    private func tapGridPass(_ item: PassGridItem) {
        switch item {
        case .scheduled(let pass): push(.passDetail(pass.id))
        case .saved(let saved): scheduling = saved
        }
    }

    // MARK: Navigation

    @ViewBuilder
    private func destination(_ route: JourneyRoute) -> some View {
        switch route {
        case .passDetail(let id):
            PassDetailView(passID: id) { push(.directions(id)) }
        case .directions(let id):
            DirectionsView(passID: id)
        case .atlas:
            AtlasView(tickets: appState.completed, onOpenCard: openFromAtlas)
        case .stamps:
            StampsView { replaceTop(with: .atlas) }
        }
    }

    /// Pushes a route unless it's already in the stack (then pops back to it instead).
    private func push(_ route: JourneyRoute) {
        if let i = path.firstIndex(of: route) {
            path.removeSubrange((i + 1)...)
        } else {
            path.append(route)
        }
    }

    /// Stamps › map button: show the Atlas in place of Stamps rather than stacking them.
    private func replaceTop(with route: JourneyRoute) {
        if path.contains(route) { push(route); return }
        if !path.isEmpty { path.removeLast() }
        path.append(route)
    }

    private func showScheduled() {
        issued = nil
        showsGrid = false
        appState.journeySegment = .scheduled
    }

    // MARK: Lift

    private var liftAnimation: Animation {
        reduceMotion ? .easeOut(duration: 0.25) : .spring(duration: 0.5, bounce: 0.2)
    }

    private func lift(_ ticket: CompletedTrek) {
        turned = false
        withAnimation(liftAnimation) { lifted = ticket }
    }

    private func putBack(animated: Bool = true) {
        guard lifted != nil else { return }
        if animated {
            withAnimation(liftAnimation) { lifted = nil; turned = false }
        } else {
            lifted = nil; turned = false
        }
    }

    private func openFromAtlas(_ id: String) {
        guard let ticket = appState.completed.first(where: { $0.id == id }) else { return }
        path.removeAll()
        showsGrid = false
        appState.journeySegment = .completed
        Task {
            try? await Task.sleep(for: .milliseconds(450))
            lift(ticket)
        }
    }
}

#Preview {
    MyJourneyView().environment(AppState()).environment(AppEnvironment())
}

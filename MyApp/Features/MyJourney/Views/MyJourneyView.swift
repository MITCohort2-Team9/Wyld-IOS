import SwiftUI

// The My Journey tab (Figma MJ/01–05): Scheduled, Saved and Completed as stacks or a grid.
// It owns the tab's navigation and every sheet opened from it, so nothing is opened twice.
struct MyJourneyView: View {
    @Environment(AppState.self) private var appState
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
    @Namespace private var ticketSpace
    @Namespace private var segmentThumb

    var body: some View {
        @Bindable var appState = appState
        NavigationStack(path: $model.path) {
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

    // The tab bar shows on the stacks, Atlas and Stamps; it hides on pass detail, directions and a lifted ticket.
    private var tabBarVisible: Bool {
        guard lifted == nil else { return false }
        return !model.pathHidesTabBar
    }

    // Header, controls, the stack or grid, the lifted ticket and the toast.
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
                    .font(NewspaperFont.system(size: 13, weight: .semibold))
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
                .font(NewspaperFont.system(size: 12))
                .foregroundStyle(JourneyStyle.text.opacity(0.55))
                .padding(.bottom, 14)
                .opacity(lifted == nil && !model.showsGrid ? 1 : 0)
                .allowsHitTesting(false)
        }
    }

    // Small hint at the bottom of the screen.
    private var hint: String {
        appState.journeySegment == .completed ? "Tap a ticket to lift it" : "Newest at the front · drag to browse · tap to lift"
    }

    // "My Journey" title with the recap, Atlas and Stamps buttons.
    private var header: some View {
        HStack(spacing: 8) {
            Text("My Journey")
                .font(WyldType.display(38, relativeTo: .largeTitle))
                .foregroundStyle(JourneyStyle.text)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 4)
            if appState.journeySegment == .completed {
                JourneyCircleButton(systemImage: "sparkle", label: "Season recap") { showRecap = true }
                    .transition(.scale.combined(with: .opacity))
            }
            JourneyCircleButton(systemImage: "map", label: "Atlas") { model.push(.atlas) }
            JourneyCircleButton(systemImage: "square.dashed", label: "Stamps") { model.push(.stamps) }
        }
        .padding(.leading, 20)
        .padding(.trailing, 16)
        .animation(.easeOut(duration: 0.25), value: appState.journeySegment)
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
                        .font(NewspaperFont.system(size: 13, weight: selected ? .semibold : .regular))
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

    // Stack / Grid switch.
    private var layoutToggle: some View {
        HStack(spacing: 0) {
            toggleHalf(symbol: "list.bullet", label: "Stack", selected: !model.showsGrid) { model.showsGrid = false }
            toggleHalf(symbol: "square.grid.2x2.fill", label: "Grid", selected: model.showsGrid) { model.showsGrid = true }
        }
        .frame(width: 56, height: 36)
        .background(JourneyStyle.glass, in: Capsule())
    }

    // One half of the Stack / Grid switch.
    private func toggleHalf(symbol: String, label: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(.easeOut(duration: 0.25)) { action() }
        } label: {
            Image(systemName: symbol)
                .font(NewspaperFont.system(size: 11, weight: .bold))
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

    // The stack or grid for the selected segment.
    @ViewBuilder
    private var content: some View {
        Group {
            switch appState.journeySegment {
            case .scheduled:
                if model.showsGrid {
                    PassGrid(items: appState.scheduled.reversed().map { .scheduled($0) }, onTap: tapGridPass)
                } else {
                    ScheduledStack(passes: appState.scheduled) { model.push(.passDetail($0.id)) }
                }
            case .saved:
                if model.showsGrid {
                    PassGrid(items: appState.saved.reversed().map { .saved($0) }, onTap: tapGridPass)
                } else {
                    SavedStack(saved: appState.saved) { scheduling = $0 }
                }
            case .completed:
                if model.showsGrid {
                    TicketGrid(tickets: appState.completed.reversed(), lifted: lifted, namespace: ticketSpace, onTap: lift)
                } else {
                    CompletedStack(tickets: appState.completed, lifted: lifted, namespace: ticketSpace,
                                   droppingID: appState.droppingTicketID, onTap: lift)
                }
            }
        }
        .id("\(appState.journeySegment.rawValue)-\(model.showsGrid)")
        .transition(.opacity.combined(with: .scale(scale: 0.98)))
        .animation(.easeOut(duration: 0.25), value: appState.journeySegment)
        .animation(.easeOut(duration: 0.25), value: model.showsGrid)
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
            AtlasView(tickets: appState.completed, onOpenCard: openFromAtlas)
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
    MyJourneyView().environment(AppState()).environment(AppEnvironment())
}

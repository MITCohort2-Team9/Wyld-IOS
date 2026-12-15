import SwiftUI
import MapKit
import CoreLocation

/// Trail Map (TM/01–TM/13) and Active trek (A/01–A/13) — one screen whose
/// chrome changes with the trek state, as in the Figma prototype.
struct TrailMapScreen: View {
    @Environment(AppEnvironment.self) private var env
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    @Bindable var vm: ActiveTrekViewModel
    var scheduledTrekID: UUID?
    /// Returns to the My Journey list; defaults to popping this screen only.
    var onExitToJourney: (() -> Void)? = nil
    /// Group trek crew (other members). Their positions are SIMULATED — see CrewSimulation.
    var crew: [CrewMember] = []
    /// A group trek, even before anyone has joined from the invite link. Defaults to
    /// "has a crew" for callers that only pass `crew`.
    var isGroupTrek: Bool? = nil
    /// Embedded use (the WYLD app's trek flow): called by the back button instead of `dismiss()`.
    var onClose: (() -> Void)? = nil
    /// Embedded use: receives the finished session instead of this screen's own
    /// after-trek flow. Completed treks are handed over at once; partial ones after
    /// the "trek saved" summary (which can still resume the trek).
    var onEnded: ((TrekSession) -> Void)? = nil

    @Namespace private var mapScope
    /// Apple Maps camera.
    @State private var camera: MapCameraPosition = .automatic
    @State private var mode: TrailMapMode = .trail
    @State private var trailCardExpanded = false
    @State private var questsExpanded = false
    @State private var selection: MapSelection?
    @State private var sheet: TrailSheet?
    @State private var showEndDialog = false
    @State private var endedSession: TrekSession?
    @State private var questDetail: Quest?
    @State private var capture: CaptureRequest?
    @State private var pendingStart = false
    @State private var accessInfoArea: RestrictedArea?
    @State private var blockingTrek: TrekSession?
    @State private var showBackOnline = false
    @State private var wasOfflineDuringTrek = false
    // Group trek
    @State private var showsGroup = false
    @State private var crewClock = Date.now
    @State private var crewToast: CrewToast?
    @State private var spreadDismissed = false
    @State private var showSOS = false

    /// A short message under the top bar (a ping sent, a sample reply, regroup set).
    struct CrewToast: Equatable {
        let id = UUID()
        let text: String
        let systemImage: String
    }

    enum MapSelection: Equatable {
        case checkpoint(Int)
        case place(String)
    }

    enum TrailSheet: Identifiable {
        case permission, mapStyle, layers, crew
        case detourReview(Detour)
        var id: String {
            switch self {
            case .permission: "permission"
            case .mapStyle: "style"
            case .layers: "layers"
            case .detourReview(let d): "detour-\(d.id)"
            case .crew: "crew"
            }
        }
    }

    private var trail: Trail { vm.trail }
    private var isGroup: Bool { isGroupTrek ?? !crew.isEmpty }
    private var prefs: MapPreferences { env.mapPreferences.preferences }
    private var isOnline: Bool { env.connectivity.isOnline }

    var body: some View {
        ZStack {
            map
                .ignoresSafeArea()

            if mode == .discoveries {
                DiscoveriesView(trail: trail, discoveries: env.trails.discoveries(forTrail: trail.id),
                                findings: env.store.findings(forTrail: trail.id))
                    .transition(.opacity)
            }

            VStack(spacing: 0) {
                topArea
                Spacer(minLength: 0)
                if mode == .trail { bottomArea }
            }

            if mode == .trail {
                rightControls
            }

            if showEndDialog {
                EndTrekDialog(
                    progressPercent: vm.progressPercentText,
                    reachedEnd: vm.progressFraction >= 0.95,
                    isRouteMapped: trail.isMapped,
                    onKeepGoing: { withAnimation { showEndDialog = false } },
                    onComplete: { finish(complete: true) },
                    onPartial: { finish(complete: false) }
                )
                .transition(.opacity)
            }
        }
        .mapScope(mapScope)
        .background(WyldColor.bgBase)
        .toolbar(.hidden, for: .navigationBar)
        .statusBarHidden(false)
        .sensoryFeedback(.success, trigger: vm.hapticEvent)
        .onAppear(perform: onAppear)
        .onDisappear { if !vm.hasStarted { env.location.stopPreview() } }
        .onChange(of: env.location.authorization) { _, _ in handleAuthorizationChange() }
        .onChange(of: isOnline) { _, online in handleConnectivity(online) }
        .onChange(of: env.sync.completedSyncCount) { _, _ in
            if wasOfflineDuringTrek && isOnline {
                wasOfflineDuringTrek = false
                withAnimation { showBackOnline = true }
                Task { try? await Task.sleep(for: .seconds(4)); withAnimation { showBackOnline = false } }
            }
        }
        .sheet(item: $sheet, content: sheetContent)
        .fullScreenCover(item: $questDetail) { quest in
            QuestDetailView(quest: vm.quest(id: quest.id) ?? quest, isTrekActive: vm.hasStarted) {
                vm.markQuestInProgress(quest.id)
                questDetail = nil
                capture = CaptureRequest(quest: vm.quest(id: quest.id))
            }
        }
        .fullScreenCover(item: $capture) { request in
            FindingCaptureFlow(vm: vm, quest: request.quest)
        }
        .fullScreenCover(item: $endedSession) { session in
            if session.status == .completed && onEnded == nil {
                AfterTrekFlow(trail: trail, session: session) {
                    endedSession = nil
                    vm.resetAfterFinish()
                    if let onExitToJourney { onExitToJourney() } else { dismiss() }
                }
            } else {
                TrekEndedView(
                    trail: trail, session: session,
                    findingsCount: session.findingIDs.count,
                    onDone: {
                        endedSession = nil
                        if let onEnded {
                            onEnded(session)
                            return
                        }
                        vm.resetAfterFinish()
                        if let onExitToJourney { onExitToJourney() } else { dismiss() }
                    },
                    onResume: session.status == .partial ? {
                        vm.reopen(session)
                        endedSession = nil
                    } : nil
                )
            }
        }
        .alert("Access information", isPresented: Binding(get: { accessInfoArea != nil }, set: { if !$0 { accessInfoArea = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(accessInfoArea?.accessInfo ?? "")
        }
        .alert("Another trek is in progress", isPresented: Binding(get: { blockingTrek != nil }, set: { if !$0 { blockingTrek = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("End your trek on \(blockingTrek.flatMap { env.trails.trail(id: $0.trailID)?.name } ?? "another trail") before starting a new one.")
        }
        .confirmationDialog("Emergency help", isPresented: $showSOS, titleVisibility: .visible) {
            if let url = CrewSOS.emergencyCallURL {
                Button("Call 112") { openURL(url) }
            }
            if let url = CrewSOS.messageURL(trailName: trail.name, location: env.location.lastLocation) {
                Button("Text my location…") { openURL(url) }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Group sync isn’t connected yet, so WYLD can’t alert your crew by itself. Call 112 if anyone is in danger, or text your location to someone you choose.")
        }
        // Moves the simulated crew every few seconds while a group trek runs.
        .task(id: vm.hasStarted && !crew.isEmpty) {
            guard vm.hasStarted && !crew.isEmpty else { return }
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(5))
                crewClock = .now
            }
        }
        .onChange(of: isSpreadOut) { _, spreadOut in if !spreadOut { spreadDismissed = false } }
        .sensoryFeedback(.warning, trigger: isSpreadOut) { _, spreadOut in spreadOut }
        .onChange(of: isGroup) { _, group in if !group { showsGroup = false } }
    }

    // MARK: - Map

    private var closedSectionLabel: some View {
        Text("Closed section · sample")
            .font(AppFont.font(.caption2).weight(.semibold))
            .foregroundStyle(AtlasPalette.cream)
            .padding(.horizontal, 6).padding(.vertical, 2)
            .background(AtlasPalette.oxblood, in: RoundedRectangle(cornerRadius: 4))
            .allowsHitTesting(false)
    }

    private func checkpointPin(_ checkpoint: Checkpoint) -> some View {
        CheckpointPin(state: vm.checkpointState(checkpoint), isSelected: selection == .checkpoint(checkpoint.index))
            .contentShape(Rectangle())
            .onTapGesture { select(.checkpoint(checkpoint.index)) }
            .accessibilityElement()
            .accessibilityLabel("Checkpoint \(checkpoint.index), \(checkpoint.name)")
            .accessibilityAddTraits(.isButton)
    }

    private func placePin(_ place: SpecialPlace) -> some View {
        SpecialPlacePin(place: place, isSelected: selection == .place(place.id))
            .contentShape(Rectangle())
            .onTapGesture { select(.place(place.id)) }
            .accessibilityElement()
            .accessibilityLabel("\(place.kind.label), \(place.name)")
            .accessibilityAddTraits(.isButton)
    }

    // MARK: - Map (Apple Maps)

    private var map: some View {
        let split = vm.routeSplit
        return Map(position: $camera, scope: mapScope) {
            // Same line as the Discover trail map: orange on a white edge. During a trek
            // the part still ahead is fainter than the part walked.
            if !trail.isMapped, walkedTrack.count > 1 {
                MapPolyline(coordinates: walkedTrack)
                    .stroke(WyldColor.mapRouteCasing, style: StrokeStyle(lineWidth: 9, lineCap: .round, lineJoin: .round))
                MapPolyline(coordinates: walkedTrack)
                    .stroke(WyldColor.mapRoute, style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
            }
            if trail.isMapped, split.ahead.count > 1 {
                MapPolyline(coordinates: split.ahead)
                    .stroke(WyldColor.mapRouteCasing, style: StrokeStyle(lineWidth: 9, lineCap: .round, lineJoin: .round))
                MapPolyline(coordinates: split.ahead)
                    .stroke(WyldColor.mapRoute.opacity(vm.hasStarted ? 0.45 : 1),
                            style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
            }
            if split.done.count > 1 {
                MapPolyline(coordinates: split.done)
                    .stroke(WyldColor.mapRouteCasing, style: StrokeStyle(lineWidth: 9, lineCap: .round, lineJoin: .round))
                MapPolyline(coordinates: split.done)
                    .stroke(WyldColor.mapRoute, style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
            }

            ForEach(vm.session?.detours ?? []) { detour in
                if detour.points.count > 1 {
                    MapPolyline(coordinates: detour.points.map(\.coordinate.clCoordinate))
                        .stroke(WyldColor.mapRecorded, style: StrokeStyle(lineWidth: 4, lineCap: .round, dash: [1, 7]))
                }
            }

            if prefs.showRestrictedAreas {
                ForEach(trail.restrictedAreas) { area in
                    MapCircle(center: area.center.clCoordinate, radius: area.radiusMeters)
                        .foregroundStyle(WyldColor.actionPrimary.opacity(0.18))
                        .stroke(WyldColor.actionPrimary, lineWidth: 1.5)
                    // Label sits to the left of the circle: the right side is under the map controls.
                    Annotation(area.title, coordinate: area.center.clCoordinate, anchor: .trailing) {
                        closedSectionLabel.offset(x: -18, y: 14)
                    }
                    .annotationTitles(.hidden)
                }
            }

            Annotation("Trailhead", coordinate: trail.trailhead.clCoordinate) { RouteStartPin() }
                .annotationTitles(.hidden)
            if trail.isMapped {
                Annotation("End of trail", coordinate: trail.endPoint.clCoordinate) { RouteEndPin() }
                    .annotationTitles(.hidden)
            }

            ForEach(crewPositions) { position in
                Annotation(position.member.name, coordinate: position.coordinate) {
                    CrewMemberPin(member: position.member)
                }
                .annotationTitles(.hidden)
            }

            if prefs.showCheckpoints {
                ForEach(trail.checkpoints) { checkpoint in
                    Annotation("Checkpoint \(checkpoint.index)", coordinate: checkpoint.coordinate.clCoordinate) {
                        checkpointPin(checkpoint)
                    }
                    .annotationTitles(.hidden)
                }
            }

            if prefs.showSpecialPlaces {
                ForEach(trail.specialPlaces) { place in
                    Annotation(place.name, coordinate: place.coordinate.clCoordinate) {
                        placePin(place)
                    }
                    .annotationTitles(.hidden)
                }
            }

            if isGroup, let point = vm.regroupPoint {
                MapCircle(center: point.clCoordinate, radius: 30)
                    .foregroundStyle(WyldColor.actionPrimary.opacity(0.14))
                    .stroke(WyldColor.actionPrimary, lineWidth: 1.5)
                Annotation("Regroup point", coordinate: point.clCoordinate) { RegroupPin() }
                    .annotationTitles(.hidden)
            }

            UserAnnotation { UserLocationPin() }
        }
        .mapStyle(mapStyle)
        .mapControls { }
        .onMapCameraChange(frequency: .onEnd) { _ in }
    }

    private var mapStyle: MapStyle {
        let elevation: MapStyle.Elevation = prefs.realisticElevation ? .realistic : .flat
        switch prefs.style {
        case .standard: return .standard(elevation: elevation, pointsOfInterest: .excludingAll, showsTraffic: false)
        case .satellite: return .imagery(elevation: elevation)
        case .hybrid: return .hybrid(elevation: elevation, pointsOfInterest: .excludingAll, showsTraffic: false)
        }
    }

    private var isFollowing: Bool { camera.followsUserLocation }

    /// Whole trail in view, clear of the top bar, right-hand controls and bottom card.
    private func showOverview(animated: Bool = true) {
        camera = .rect(trailRect)
    }

    private func followUser(animated: Bool = true) {
        camera = .userLocation(followsHeading: false, fallback: .region(trailRegion))
    }

    /// The mapped route, or for a GPS-only trail the trailhead with ~1 km around it
    /// plus anything already walked (a single point would zoom the map right in).
    private var overviewCoordinates: [CLLocationCoordinate2D] {
        guard !trail.isMapped else { return trail.route.map(\.clCoordinate) }
        let h = trail.trailhead
        let box = [CLLocationCoordinate2D(latitude: h.latitude - 0.006, longitude: h.longitude - 0.006),
                   CLLocationCoordinate2D(latitude: h.latitude + 0.006, longitude: h.longitude + 0.006)]
        return box + walkedTrack
    }

    /// Your own GPS track (drawn on GPS-only trails, which have no mapped route).
    private var walkedTrack: [CLLocationCoordinate2D] {
        (vm.session?.path ?? []).map(\.coordinate.clCoordinate)
    }

    /// SIMULATED crew positions (group trek). They drift slowly while the trek runs.
    private var liveCrewPositions: [CrewPosition] {
        guard !crew.isEmpty else { return [] }
        return CrewSimulation.positions(crew: crew, progressMeters: vm.session?.routeProgressMeters ?? 0,
                                        geometry: vm.geometry, userLocation: env.location.lastLocation,
                                        isMapped: trail.isMapped,
                                        time: vm.hasStarted ? vm.elapsed(at: crewClock) : 0)
    }

    /// Crew pins on the map, hidden when the Group members layer is off.
    private var crewPositions: [CrewPosition] {
        prefs.showGroupMembers ? liveCrewPositions : []
    }

    /// The group is further apart than CrewSimulation.spreadThreshold during the trek.
    private var isSpreadOut: Bool {
        guard vm.hasStarted, let spread = CrewSimulation.spread(liveCrewPositions) else { return false }
        return spread > CrewSimulation.spreadThreshold
    }

    private var showsSpreadWarning: Bool {
        isSpreadOut && !spreadDismissed && vm.banner == nil && mode == .trail
    }

    /// Metres from you to the regroup point.
    private var regroupDistance: Int? {
        guard let point = vm.regroupPoint, let here = env.location.lastLocation else { return nil }
        return Int(here.distance(from: point.location).rounded())
    }

    private var trailRegion: MKCoordinateRegion {
        MKCoordinateRegion(trailRect)
    }

    /// The whole trail, framed in the part of the screen the chrome leaves free:
    /// the top bar (~16%), the right-hand controls (~22%) and the bottom card (~30%).
    private var trailRect: MKMapRect {
        let points = overviewCoordinates.map(MKMapPoint.init)
        guard let first = points.first else { return .world }
        var minX = first.x, maxX = first.x, minY = first.y, maxY = first.y
        for p in points {
            minX = min(minX, p.x); maxX = max(maxX, p.x)
            minY = min(minY, p.y); maxY = max(maxY, p.y)
        }
        let minSpan = 500 * MKMapPointsPerMeterAtLatitude(first.coordinate.latitude)
        let w = max(maxX - minX, minSpan) * 1.15, h = max(maxY - minY, minSpan) * 1.15
        let left = 0.06, right = 0.22, top = 0.16, bottom = vm.hasStarted ? 0.42 : 0.30
        let fullW = w / (1 - left - right), fullH = h / (1 - top - bottom)
        let midX = (minX + maxX) / 2, midY = (minY + maxY) / 2
        return MKMapRect(x: midX - w / 2 - fullW * left, y: midY - h / 2 - fullH * top, width: fullW, height: fullH)
    }

    // MARK: - Chrome

    private var topArea: some View {
        VStack(alignment: .center, spacing: 8) {
            // Back button pinned left; the switcher is centred on the screen.
            ZStack {
                HStack {
                    GlassCircleButton(systemImage: "chevron.left", accessibilityLabel: "Back") {
                        if mode == .discoveries { withAnimation { mode = .trail } }
                        else if let onClose { onClose() } else { dismiss() }
                    }
                    Spacer()
                }
                if vm.hasStarted {
                    TimelineView(.periodic(from: .now, by: 1)) { context in
                        ElapsedNotch(elapsed: vm.elapsed(at: context.date), isPaused: vm.isPaused)
                    }
                } else {
                    TrailSwitcher(mode: $mode)
                }
            }

            if mode == .trail {
                if !crew.isEmpty {
                    CrewChip(count: crew.count) { sheet = .crew }
                }
                if let detour = vm.activeDetour {
                    DetourChip(detour: detour,
                               onPause: vm.toggleDetourPause,
                               onFinish: { if let d = vm.finishDetour() { sheet = .detourReview(d) } })
                }

                Group {
                    if showBackOnline {
                        InkToast(text: "Back online · synced", systemImage: "checkmark")
                    } else if vm.hasStarted && !isOnline {
                        InkToast(text: "Finds will sync when you’re back online", systemImage: "wifi.slash")
                    }
                }
                .transition(.move(edge: .top).combined(with: .opacity))

                if let crewToast {
                    InkToast(text: crewToast.text, systemImage: crewToast.systemImage)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }

                if let banner = vm.banner {
                    bannerView(banner)
                        .transition(.move(edge: .top).combined(with: .opacity))
                } else if showsSpreadWarning, let far = CrewSimulation.furthest(liveCrewPositions) {
                    spreadWarning(far)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 4)
        .animation(.spring(duration: 0.35), value: vm.banner)
        .animation(.spring(duration: 0.35), value: showBackOnline)
        .animation(.spring(duration: 0.35), value: crewToast)
        .animation(.spring(duration: 0.35), value: showsSpreadWarning)
    }

    /// "The group is spreading out" (sample positions).
    private func spreadWarning(_ far: CrewPosition) -> some View {
        AlertCard(
            systemImage: "person.3.sequence", tint: WyldColor.statusWarning, tintSoft: WyldColor.statusWarningSoft,
            title: "The group is spreading out",
            message: "\(far.member.name) is \(CrewSimulation.relativeText(far.metersAhead)). Agree on a place to meet before you lose each other.",
            detail: "Spread \(CrewSimulation.spread(liveCrewPositions) ?? 0) m · sample positions",
            primaryTitle: vm.regroupPoint == nil ? "Set regroup point" : "Show regroup point",
            secondaryTitle: "Dismiss",
            onPrimary: {
                if vm.regroupPoint == nil { setRegroupPoint() } else { showRegroupPoint() }
                spreadDismissed = true
            },
            onSecondary: { spreadDismissed = true }
        )
    }

    @ViewBuilder
    private func bannerView(_ banner: TrekBanner) -> some View {
        switch banner {
        case .questAvailable(let quest):
            QuestAvailableBanner(quest: quest) {
                vm.dismissBanner()
                questDetail = vm.quest(id: quest.id)
            }
        case .checkpointReached(let checkpoint):
            CheckpointReachedBanner(checkpoint: checkpoint)
        case .offRoute(let meters):
            AlertCard(
                systemImage: "arrow.triangle.turn.up.right.diamond", tint: WyldColor.statusWarning, tintSoft: WyldColor.statusWarningSoft,
                title: "You’re moving off the trail",
                message: "Your current location appears to be away from the planned route.",
                detail: "\(meters) m from route · GPS ±\(Int(env.location.lastLocation?.horizontalAccuracy ?? 0)) m",
                primaryTitle: "Back to Trail", secondaryTitle: "Record Detour",
                onPrimary: {
                    vm.dismissBanner()
                    withAnimation { followUser() }
                },
                onSecondary: vm.startDetour
            )
        case .restricted(let area, let ahead):
            AlertCard(
                systemImage: "exclamationmark.triangle", tint: WyldColor.actionPrimary, tintSoft: WyldColor.actionDangerSoft,
                title: area.title, message: area.message,
                detail: "\(ahead) m ahead · affects segment \(area.affectsSegment)",
                primaryTitle: "View access info", secondaryTitle: "Dismiss",
                onPrimary: { accessInfoArea = area },
                onSecondary: vm.dismissBanner
            )
        case .findingSubmitted(let questTitle):
            FindingSubmittedCard(questTitle: questTitle, questPercentText: vm.questSummary.percentText, isOnline: isOnline)
                .onTapGesture { vm.dismissBanner() }
        }
    }

    private var rightControls: some View {
        VStack(spacing: 10) {
            MapControlsStack(
                isFollowing: isFollowing,
                onStyle: { sheet = .mapStyle },
                onLayers: { sheet = .layers },
                onRecenter: recenter
            )
            if !vm.hasStarted {
                CameraFAB { capture = CaptureRequest(quest: nil) }
                    .padding(.trailing, -4)
            }
            MapCompass(scope: mapScope)
                .mapControlVisibility(.automatic)
        }
        .padding(.trailing, 16)
        .padding(.top, 62)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
        .opacity((vm.banner == nil && !showsSpreadWarning) || !bannerCoversControls ? 1 : 0)
    }

    private var bannerCoversControls: Bool {
        // The crew chip pushes every banner down into the controls column.
        if isGroup && mode == .trail { return true }
        return switch vm.banner {
        case .offRoute, .restricted, .findingSubmitted: true
        default: false
        }
    }

    @ViewBuilder
    private var bottomArea: some View {
        if let selection, let preview = selectionPreview(selection) {
            preview
                .padding(.horizontal, 16)
                .padding(.bottom, vm.hasStarted ? 8 : 12)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            if vm.hasStarted { questPanel }
        } else if vm.hasStarted {
            VStack(spacing: 12) {
                if !questsExpanded && isGroup {
                    TrekGroupSwitch(showsGroup: $showsGroup, partySize: crew.count + 1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 16)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
                if !questsExpanded && showsGroup && isGroup {
                    GroupStatusCard(
                        positions: liveCrewPositions,
                        crewCount: crew.count,
                        isPaused: vm.isPaused,
                        regroupDistance: regroupDistance,
                        hasRegroupPoint: vm.regroupPoint != nil,
                        onPing: sendPing,
                        onSetRegroup: setRegroupPoint,
                        onShowRegroup: showRegroupPoint,
                        onClearRegroup: clearRegroupPoint,
                        onSOS: { showSOS = true }
                    )
                    .padding(.horizontal, 16)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                } else if !questsExpanded {
                    TimelineView(.periodic(from: .now, by: 1)) { context in
                        ActiveStatsCard(
                            isRouteMapped: trail.isMapped,
                            distanceMeters: vm.session?.distanceMeters ?? 0,
                            climbMeters: vm.session?.climbMeters ?? 0,
                            progressFraction: vm.progressFraction,
                            progressText: vm.progressPercentText,
                            returnEstimate: vm.returnEstimate(at: context.date),
                            isPaused: vm.isPaused,
                            onPause: vm.pause,
                            onCamera: { capture = CaptureRequest(quest: nil) },
                            onResume: vm.resume,
                            onEnd: { withAnimation { showEndDialog = true } }
                        )
                    }
                    .padding(.horizontal, 16)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
                questPanel
            }
        } else {
            TrailCard(
                trail: trail,
                isOfflineReady: env.store.isDownloaded(trail.id),
                isExpanded: $trailCardExpanded,
                onStart: requestStart
            )
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
            .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }

    private var questPanel: some View {
        QuestPanel(quests: vm.quests, summary: vm.questSummary, isExpanded: $questsExpanded) { quest in
            questDetail = quest
        }
    }

    private func selectionPreview(_ selection: MapSelection) -> AnyView? {
        switch selection {
        case .checkpoint(let index):
            guard let checkpoint = trail.checkpoints.first(where: { $0.index == index }) else { return nil }
            return AnyView(CheckpointPreviewCard(
                checkpoint: checkpoint,
                state: vm.checkpointState(checkpoint),
                quests: vm.quests.filter { $0.checkpointIndex == index },
                hasStarted: vm.hasStarted,
                onQuest: { questDetail = $0 },
                onClose: { withAnimation { self.selection = nil } }
            ))
        case .place(let id):
            guard let place = trail.specialPlaces.first(where: { $0.id == id }) else { return nil }
            return AnyView(SpecialPlacePreviewCard(
                place: place,
                distanceText: distanceText(to: place),
                onDetails: { openInMaps(place) },
                onClose: { withAnimation { self.selection = nil } }
            ))
        }
    }

    // MARK: - Sheets

    @ViewBuilder
    private func sheetContent(_ sheet: TrailSheet) -> some View {
        switch sheet {
        case .permission:
            LocationPermissionSheet(
                isDenied: env.location.isDenied,
                onContinue: {
                    if env.location.isDenied {
                        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                    } else {
                        pendingStart = true
                        env.location.requestPermission()
                    }
                },
                onNotNow: { self.sheet = nil }
            )
            .presentationDetents([.medium, .large])
            .presentationCornerRadius(28)
            .presentationBackground(WyldColor.bgSurface)
        case .mapStyle:
            MapStyleSheet(preferences: Binding(get: { env.mapPreferences.preferences },
                                               set: { env.mapPreferences.preferences = $0 }),
                          center: trail.trailhead.clCoordinate, trailID: trail.id)
                .presentationDetents([.height(380)])
                .presentationCornerRadius(28)
                .presentationBackground(WyldColor.bgSurface)
        case .layers:
            MapLayersSheet(preferences: Binding(get: { env.mapPreferences.preferences },
                                                set: { env.mapPreferences.preferences = $0 }),
                           isGroupTrek: isGroup,
                           connectivity: env.connectivity)
                .presentationDetents([.medium, .large])
                .presentationCornerRadius(28)
                .presentationBackground(WyldColor.bgSurface)
        case .crew:
            CrewSheet(positions: liveCrewPositions)
                .presentationDetents([.medium, .large])
                .presentationCornerRadius(28)
                .presentationBackground(WyldColor.bgSurface)
        case .detourReview(let detour):
            DetourReviewSheet(
                detour: detour,
                onSubmit: { name, type in
                    vm.submitDetour(id: detour.id, name: name, pathType: type)
                    self.sheet = nil
                },
                onDiscard: {
                    vm.discardDetour(id: detour.id)
                    self.sheet = nil
                }
            )
            .presentationDetents([.large])
            .presentationCornerRadius(28)
            .presentationBackground(WyldColor.bgSurface)
            .interactiveDismissDisabled()
        }
    }

    // MARK: - Actions

    private func onAppear() {
        // Open on the same standard map as Discover; Satellite and Hybrid stay a choice for this visit.
        if prefs.style != .standard { env.mapPreferences.preferences.style = .standard }
        if vm.isRunning { followUser(animated: false) } else { showOverview(animated: false) }
        env.location.startPreview()
        wasOfflineDuringTrek = !isOnline && vm.hasStarted
    }

    private func requestStart() {
        if let other = env.trekInProgress, other.trailID != trail.id {
            blockingTrek = other
            return
        }
        if env.location.isAuthorized {
            startTrek()
        } else {
            sheet = .permission
        }
    }

    private func startTrek() {
        withAnimation(.spring(duration: 0.45)) {
            trailCardExpanded = false
            selection = nil
            vm.start(scheduledTrekID: scheduledTrekID)
            followUser()
        }
    }

    private func handleAuthorizationChange() {
        if env.location.isAuthorized {
            env.location.startPreview()
            if pendingStart {
                pendingStart = false
                sheet = nil
                startTrek()
            }
        } else if env.location.isDenied, pendingStart {
            pendingStart = false
        }
    }

    private func handleConnectivity(_ online: Bool) {
        if !online && vm.hasStarted { wasOfflineDuringTrek = true }
    }

    private func recenter() {
        withAnimation(.easeInOut(duration: 0.5)) {
            if (vm.hasStarted || env.location.lastLocation != nil) && !isFollowing {
                followUser()
            } else {
                showOverview()
            }
        }
    }

    private func select(_ newSelection: MapSelection) {
        withAnimation(.spring(duration: 0.35)) {
            selection = selection == newSelection ? nil : newSelection
            questsExpanded = false
        }
    }

    private func finish(complete: Bool) {
        withAnimation { showEndDialog = false }
        guard let ended = vm.end(complete: complete) else { return }
        // Embedded: a completed trek goes straight to the app's after-trek flow.
        if ended.status == .completed, let onEnded {
            onEnded(ended)
        } else {
            endedSession = ended
        }
    }

    // MARK: - Group trek actions

    /// Sends a quick message to the crew (SAMPLE: shown here, then a sample reply).
    private func sendPing(_ ping: CrewPing) {
        guard let first = crew.first else {
            showCrewToast("No one has joined yet · share your invite link", systemImage: "link")
            return
        }
        showCrewToast("“\(ping.title)” sent to crew · sample", systemImage: ping.systemImage)
        Task {
            try? await Task.sleep(for: .seconds(3))
            showCrewToast("\(first.name): \(ping.sampleReply) · sample", systemImage: "bubble.left.fill")
        }
    }

    /// Drops the regroup point where you are (or, before a GPS fix, at your place on the route).
    private func setRegroupPoint() {
        let point: Coordinate?
        if let here = env.location.lastLocation {
            point = Coordinate(here.coordinate)
        } else if trail.isMapped {
            point = vm.geometry.coordinate(atDistance: vm.session?.routeProgressMeters ?? 0)
        } else {
            point = nil
        }
        guard let point else {
            showCrewToast("Waiting for GPS to set a regroup point", systemImage: "location.slash")
            return
        }
        withAnimation(.spring(duration: 0.35)) { vm.regroupPoint = point }
        showCrewToast("Regroup point set here", systemImage: "flag.fill")
    }

    private func showRegroupPoint() {
        guard let point = vm.regroupPoint else { return }
        // The bottom half of the screen is under the crew card, so the map is centred
        // a little south of the point: the flag lands in the clear upper part.
        let span: CLLocationDistance = 600
        let center = CLLocationCoordinate2D(latitude: point.latitude - span * 0.22 / 111_000, longitude: point.longitude)
        withAnimation(.easeInOut(duration: 0.5)) {
            camera = .region(MKCoordinateRegion(center: center, latitudinalMeters: span, longitudinalMeters: span))
        }
    }

    private func clearRegroupPoint() {
        withAnimation(.spring(duration: 0.35)) { vm.regroupPoint = nil }
        showCrewToast("Regroup point cleared", systemImage: "flag.slash")
    }

    /// Shows a crew message for 3 seconds (a newer one replaces it).
    private func showCrewToast(_ text: String, systemImage: String) {
        let toast = CrewToast(text: text, systemImage: systemImage)
        crewToast = toast
        Task {
            try? await Task.sleep(for: .seconds(3))
            if crewToast?.id == toast.id { crewToast = nil }
        }
    }

    private func distanceText(to place: SpecialPlace) -> String {
        var parts = ["\(place.offTrailMeters) m off trail"]
        if let here = env.location.lastLocation {
            parts.append(WyldFormat.distance(here.distance(from: place.coordinate.location)) + " away")
        }
        return parts.joined(separator: " · ")
    }

    private func openInMaps(_ place: SpecialPlace) {
        let item = MKMapItem(location: place.coordinate.location, address: nil)
        item.name = place.name
        item.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeWalking])
    }
}

struct CaptureRequest: Identifiable {
    let id = UUID()
    var quest: Quest?
}

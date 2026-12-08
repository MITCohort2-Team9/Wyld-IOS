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
    /// Embedded use (the WYLD app's trek flow): called by the back button instead of `dismiss()`.
    var onClose: (() -> Void)? = nil
    /// Embedded use: receives the finished session instead of this screen's own
    /// after-trek flow. Completed treks are handed over at once; partial ones after
    /// the "trek saved" summary (which can still resume the trek).
    var onEnded: ((TrekSession) -> Void)? = nil

    @Namespace private var mapScope
    /// Apple Maps camera (satellite / hybrid styles).
    @State private var camera: MapCameraPosition = .automatic
    /// Vintage atlas camera (default style).
    @State private var atlas = AtlasMapController()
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
    private var prefs: MapPreferences { env.mapPreferences.preferences }
    private var isOnline: Bool { env.connectivity.isOnline }
    /// The default "Vintage" style renders with MapLibre; satellite and hybrid stay on Apple Maps.
    private var isVintage: Bool { prefs.style == .standard }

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
        .onChange(of: env.location.lastLocation) { _, location in
            if let location { atlas.userMoved(to: location.coordinate) }
        }
        .onChange(of: prefs.style) { _, _ in
            // Carry the camera intent across map engines.
            if isFollowing { followUser(animated: false) } else { showOverview(animated: false) }
        }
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
    }

    // MARK: - Map

    @ViewBuilder
    private var map: some View {
        if isVintage { vintageMap } else { appleMap }
    }

    // MARK: Vintage atlas (MapLibre + OpenStreetMap)

    private var vintageMap: some View {
        let split = vm.routeSplit
        return VintageMapView(
            controller: atlas,
            overlays: AtlasOverlays(
                routeAhead: trail.isMapped ? split.ahead.map { Coordinate($0) } : [],
                // GPS-only trail: there is no mapped route, so draw the path you've walked.
                routeDone: trail.isMapped ? split.done.map { Coordinate($0) } : walkedTrack.map { Coordinate($0) },
                isTrekActive: vm.hasStarted,
                detours: (vm.session?.detours ?? []).map { $0.points.map(\.coordinate) },
                closedAreas: prefs.showRestrictedAreas
                    ? trail.restrictedAreas.map { .init(center: $0.center, radiusMeters: $0.radiusMeters) } : []
            ),
            markers: atlasMarkers,
            contoursTrailID: trail.id,
            showsContours: prefs.showContours,
            showsRelief: prefs.realisticElevation,
            // During a trek the stats card and quest panel cover the lower part of the screen.
            contentInsets: UIEdgeInsets(top: 60, left: 0, bottom: vm.hasStarted ? 300 : 0, right: 0)
        )
    }

    private var atlasMarkers: [AtlasMarker] {
        var markers: [AtlasMarker] = []
        if prefs.showRestrictedAreas {
            for area in trail.restrictedAreas {
                // Label to the left of the area: the right side is under the map controls.
                markers.append(AtlasMarker(id: "closed-\(area.id)", coordinate: area.center.clCoordinate, anchor: .trailing,
                                           view: AnyView(closedSectionLabel.padding(.trailing, 18).padding(.top, 28))))
            }
        }
        markers.append(AtlasMarker(id: "start", coordinate: trail.trailhead.clCoordinate, view: AnyView(RouteStartPin())))
        if trail.isMapped {
            markers.append(AtlasMarker(id: "end", coordinate: trail.endPoint.clCoordinate, view: AnyView(RouteEndPin())))
        }
        for position in crewPositions {
            markers.append(AtlasMarker(id: position.id, coordinate: position.coordinate,
                                       view: AnyView(CrewMemberPin(member: position.member).allowsHitTesting(false))))
        }
        if prefs.showSpecialPlaces {
            for place in trail.specialPlaces {
                markers.append(AtlasMarker(id: "place-\(place.id)", coordinate: place.coordinate.clCoordinate, anchor: .bottom,
                                           view: AnyView(placePin(place))))
            }
        }
        if prefs.showCheckpoints {
            for checkpoint in trail.checkpoints {
                markers.append(AtlasMarker(id: "cp-\(checkpoint.index)", coordinate: checkpoint.coordinate.clCoordinate,
                                           anchor: .bottom, view: AnyView(checkpointPin(checkpoint))))
            }
        }
        if let here = env.location.lastLocation, env.location.isAuthorized {
            markers.append(AtlasMarker(id: "you", coordinate: here.coordinate,
                                       view: AnyView(UserLocationPin().allowsHitTesting(false))))
        }
        return markers
    }

    private var closedSectionLabel: some View {
        Text("Closed section · sample")
            .font(NewspaperFont.font(.caption2).weight(.semibold))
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

    // MARK: Apple Maps (satellite / hybrid)

    private var appleMap: some View {
        let split = vm.routeSplit
        return Map(position: $camera, scope: mapScope) {
            if !trail.isMapped, walkedTrack.count > 1 {
                MapPolyline(coordinates: walkedTrack)
                    .stroke(WyldColor.routeMain, style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round))
            }
            if trail.isMapped, split.ahead.count > 1 {
                MapPolyline(coordinates: split.ahead)
                    .stroke(WyldColor.routeMain.opacity(vm.hasStarted ? 0.4 : 1),
                            style: StrokeStyle(lineWidth: 7, lineCap: .round, lineJoin: .round))
            }
            if split.done.count > 1 {
                MapPolyline(coordinates: split.done)
                    .stroke(WyldColor.routeMain, style: StrokeStyle(lineWidth: 7, lineCap: .round, lineJoin: .round))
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
                    Annotation("Checkpoint \(checkpoint.index)", coordinate: checkpoint.coordinate.clCoordinate, anchor: .bottom) {
                        checkpointPin(checkpoint)
                    }
                    .annotationTitles(.hidden)
                }
            }

            if prefs.showSpecialPlaces {
                ForEach(trail.specialPlaces) { place in
                    Annotation(place.name, coordinate: place.coordinate.clCoordinate, anchor: .bottom) {
                        placePin(place)
                    }
                    .annotationTitles(.hidden)
                }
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
        case .standard: return .standard(elevation: elevation, emphasis: .muted, pointsOfInterest: .excludingAll, showsTraffic: false)
        case .satellite: return .imagery(elevation: elevation)
        case .hybrid: return .hybrid(elevation: elevation, pointsOfInterest: .excludingAll, showsTraffic: false)
        }
    }

    private var isFollowing: Bool { isVintage ? atlas.isFollowing : camera.followsUserLocation }

    /// Whole trail in view, clear of the top bar, right-hand controls and bottom card.
    private func showOverview(animated: Bool = true) {
        camera = .region(trailRegion)
        atlas.fit(overviewCoordinates,
                  // During a trek the map's content inset already clears the bottom panels.
                  padding: UIEdgeInsets(top: 70, left: 44, bottom: vm.hasStarted ? 30 : 210, right: 76),
                  animated: animated)
    }

    private func followUser(animated: Bool = true) {
        camera = .userLocation(followsHeading: false, fallback: .region(trailRegion))
        atlas.follow(env.location.lastLocation?.coordinate, animated: animated)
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

    /// SIMULATED crew positions (group trek), hidden when the layer is off.
    private var crewPositions: [CrewPosition] {
        guard !crew.isEmpty, prefs.showGroupMembers else { return [] }
        return CrewSimulation.positions(crew: crew, progressMeters: vm.session?.routeProgressMeters ?? 0,
                                        geometry: vm.geometry, userLocation: env.location.lastLocation,
                                        isMapped: trail.isMapped)
    }

    private var trailRegion: MKCoordinateRegion {
        let points = overviewCoordinates
        let lats = points.map(\.latitude), lons = points.map(\.longitude)
        let minLat = lats.min() ?? 0, maxLat = lats.max() ?? 0
        let minLon = lons.min() ?? 0, maxLon = lons.max() ?? 0
        // Fit the route to ~80% of the width; on a tall phone the height has room to spare,
        // so the route centred vertically stays clear of the bottom card.
        let spanLat = max(0.004, (maxLat - minLat) * 1.4)
        let spanLon = max(0.004, (maxLon - minLon) * 1.25)
        let center = CLLocationCoordinate2D(latitude: (minLat + maxLat) / 2 - spanLat * 0.05, longitude: (minLon + maxLon) / 2)
        return MKCoordinateRegion(center: center, span: MKCoordinateSpan(latitudeDelta: spanLat, longitudeDelta: spanLon))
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

                if let banner = vm.banner {
                    bannerView(banner)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 4)
        .animation(.spring(duration: 0.35), value: vm.banner)
        .animation(.spring(duration: 0.35), value: showBackOnline)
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
            if isVintage {
                AtlasCompassButton(heading: atlas.heading, action: atlas.resetNorth)
            } else {
                MapCompass(scope: mapScope)
                    .mapControlVisibility(.automatic)
            }
        }
        .padding(.trailing, 16)
        .padding(.top, 62)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
        .opacity(vm.banner == nil || !bannerCoversControls ? 1 : 0)
    }

    private var bannerCoversControls: Bool {
        // The crew chip pushes every banner down into the controls column.
        if !crew.isEmpty && mode == .trail { return true }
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
                if !questsExpanded {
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
                           isGroupTrek: !crew.isEmpty,
                           connectivity: env.connectivity)
                .presentationDetents([.medium, .large])
                .presentationCornerRadius(28)
                .presentationBackground(WyldColor.bgSurface)
        case .crew:
            CrewSheet(positions: crewPositions)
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

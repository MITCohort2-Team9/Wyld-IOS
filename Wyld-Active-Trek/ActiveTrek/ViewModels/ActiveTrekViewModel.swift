import Foundation
import CoreLocation
import Observation

/// Transient notices shown at the top of the trail map (A/03, A/04, A/07, C/04).
enum TrekBanner: Equatable, Identifiable {
    case checkpointReached(Checkpoint)
    case questAvailable(Quest)
    case offRoute(meters: Int)
    case restricted(RestrictedArea, aheadMeters: Int)
    case findingSubmitted(questTitle: String?)

    var id: String {
        switch self {
        case .checkpointReached(let c): "cp-\(c.index)"
        case .questAvailable(let q): "quest-\(q.id)"
        case .offRoute: "off-route"
        case .restricted(let a, _): "restricted-\(a.id)"
        case .findingSubmitted: "finding"
        }
    }
}

/// Input for a new finding (C/03).
struct FindingDraft {
    var imageData: Data
    var capturedAt: Date
    var location: CLLocation?
    var quest: Quest?
    var type: String?
    var note: String = ""
    // Nature record
    var category: NatureCategory? = nil
    var species: SpeciesInfo? = nil
    var detail: String? = nil
    var count: Int? = nil
    var confidence: IDConfidence? = nil
}

/// Owns one trail's trek: GPS processing, progress, checkpoints, quests,
/// findings, detours and the start → pause → end lifecycle.
@Observable
final class ActiveTrekViewModel {
    let trail: Trail
    let geometry: RouteGeometry

    private(set) var session: TrekSession?
    var banner: TrekBanner?
    private(set) var isOffRoute = false
    private(set) var offRouteMeters = 0
    /// Increments on events that deserve a haptic (checkpoint reached etc.).
    private(set) var hapticEvent = 0
    /// Group trek: where the crew should meet up (set from the Group panel). Kept while
    /// the trek runs, so leaving and reopening the map doesn't lose it.
    var regroupPoint: Coordinate?

    @ObservationIgnored private unowned let environment: AppEnvironment
    @ObservationIgnored private var consecutiveOffRouteFixes = 0
    @ObservationIgnored private var offRouteDismissedAt: Date?
    @ObservationIgnored private var dismissedRestrictions: Set<String> = []
    @ObservationIgnored private var warnedRestrictions: Set<String> = []
    @ObservationIgnored private var fixesSinceSave = 0
    @ObservationIgnored private var bannerTask: Task<Void, Never>?

    // Tuning
    private let checkpointRadius: CLLocationDistance = 35
    private let maxUsableAccuracy: CLLocationAccuracy = 50
    private let offRouteThreshold: CLLocationDistance = 40
    private let backOnRouteThreshold: CLLocationDistance = 25
    private let restrictedWarningDistance: CLLocationDistance = 250

    init(trail: Trail, environment: AppEnvironment) {
        self.trail = trail
        self.geometry = RouteGeometry(trail.route)
        self.environment = environment
    }

    private var location: LocationService { environment.location }
    private var store: TrekStore { environment.store }

    // MARK: - Derived state

    var status: TrekStatus? { session?.status }
    var isRunning: Bool { session?.status == .active }
    var isPaused: Bool { session?.status == .paused }
    var hasStarted: Bool { session.map { !$0.status.isFinished } ?? false }

    var quests: [Quest] { session?.quests ?? trail.questTemplates }
    var questSummary: QuestSummary { QuestSummary(quests: quests) }

    var progressFraction: Double { session?.progressFraction ?? 0 }
    var progressPercentText: String { "\(Int((progressFraction * 100).rounded()))%" }

    var activeDetour: Detour? {
        guard let detour = session?.detours.last, detour.endedAt == nil else { return nil }
        return detour
    }

    func checkpointState(_ checkpoint: Checkpoint) -> CheckpointState {
        guard let session else { return .locked }
        if session.reachedCheckpoints.contains(checkpoint.index) { return .completed }
        let nextIndex = (session.reachedCheckpoints.max() ?? 0) + 1
        return checkpoint.index == nextIndex ? .available : .locked
    }

    func quest(id: String) -> Quest? { quests.first { $0.id == id } }

    func elapsed(at now: Date) -> TimeInterval { session?.elapsed(at: now) ?? 0 }

    /// Time to walk back to the trailhead at the current moving pace.
    func returnEstimate(at now: Date) -> TimeInterval? {
        guard let session, session.routeProgressMeters > 150 else { return nil }
        let elapsed = session.elapsed(at: now)
        guard elapsed > 120, session.distanceMeters > 100 else { return nil }
        let speed = session.distanceMeters / elapsed
        guard speed > 0.1 else { return nil }
        return session.routeProgressMeters / speed
    }

    /// Splits the mapped route into walked / ahead parts for drawing.
    var routeSplit: (done: [CLLocationCoordinate2D], ahead: [CLLocationCoordinate2D]) {
        geometry.split(atDistance: session?.routeProgressMeters ?? 0)
    }

    var restrictedAreas: [RestrictedArea] { trail.restrictedAreas }

    // MARK: - Lifecycle

    /// Explicit Start Trek. Requires location permission to have been granted.
    func start(scheduledTrekID: UUID? = nil) {
        guard location.isAuthorized, !hasStarted else { return }
        regroupPoint = nil
        let now = Date.now
        var quests = trail.questTemplates
        for i in quests.indices where quests[i].checkpointIndex != nil {
            quests[i].state = .locked
        }
        session = TrekSession(
            id: UUID(), trailID: trail.id, scheduledTrekID: scheduledTrekID,
            startedAt: now, status: .active, lastResumedAt: now,
            routeLengthMeters: geometry.length, quests: quests
        )
        isOffRoute = false
        consecutiveOffRouteFixes = 0
        dismissedRestrictions = []
        warnedRestrictions = []
        beginTracking()
        if let current = location.lastLocation, now.timeIntervalSince(current.timestamp) < 30 {
            handle(current)
        }
        persist()
    }

    func pause() {
        guard var s = session, s.status == .active else { return }
        let now = Date.now
        s.accumulatedActiveSeconds = s.elapsed(at: now)
        s.lastResumedAt = nil
        s.pausedAt = now
        s.status = .paused
        if var detour = s.detours.last, detour.endedAt == nil, let resumed = detour.lastResumedAt {
            detour.activeSeconds += now.timeIntervalSince(resumed)
            detour.lastResumedAt = nil
            s.detours[s.detours.count - 1] = detour
        }
        session = s
        location.stopTracking()
        persist()
    }

    func resume() {
        guard var s = session, s.status == .paused else { return }
        s.status = .active
        s.lastResumedAt = .now
        s.pausedAt = nil
        session = s
        beginTracking()
        persist()
    }

    /// Explicit End Trek. `complete == false` saves a partial trek (A/10p).
    @discardableResult
    func end(complete: Bool) -> TrekSession? {
        guard var s = session, !s.status.isFinished else { return nil }
        let now = Date.now
        s.accumulatedActiveSeconds = s.elapsed(at: now)
        s.lastResumedAt = nil
        s.endedAt = now
        s.status = complete ? .completed : .partial
        if var detour = s.detours.last, detour.endedAt == nil {
            detour.endedAt = now
            s.detours[s.detours.count - 1] = detour
        }
        session = s
        location.stopTracking()
        location.onLocation = nil
        banner = nil
        isOffRoute = false
        persist()
        environment.sync.enqueue(.session(s.id))
        return s
    }

    /// Re-opens a partial trek that was just ended (A/10p "Resume trek").
    func reopen(_ ended: TrekSession) {
        guard ended.status == .partial else { return }
        var s = ended
        s.status = .paused
        s.endedAt = nil
        s.pausedAt = .now
        session = s
        persist()
        resume()
    }

    /// After a finished trek, clears the map back to the trail preview.
    func resetAfterFinish() {
        guard session?.status.isFinished == true else { return }
        session = nil
        regroupPoint = nil
    }

    /// Restores an unfinished trek after relaunch.
    func restore(_ restored: TrekSession) {
        session = restored
        if restored.status == .active {
            beginTracking()
        }
    }

    private func beginTracking() {
        location.onLocation = { [weak self] fix in self?.handle(fix) }
        location.startTracking()
    }

    // MARK: - GPS processing

    func handle(_ fix: CLLocation) {
        guard var s = session, s.status == .active else { return }
        guard fix.horizontalAccuracy >= 0, fix.horizontalAccuracy <= maxUsableAccuracy else { return }

        let point = TrackPoint(fix)
        if let previous = s.path.last {
            let step = fix.distance(from: previous.location)
            // Ignore jitter smaller than the combined accuracy.
            guard step >= max(3, min(fix.horizontalAccuracy, previous.horizontalAccuracy) * 0.5) else { return }
            s.distanceMeters += step
            if fix.verticalAccuracy >= 0, fix.verticalAccuracy < 15, previous.verticalAccuracy >= 0 {
                let rise = fix.altitude - previous.altitude
                if rise > 2 { s.climbMeters += rise }
            }
        }
        s.path.append(point)

        // Progress along the mapped route (never goes backwards).
        // Prefer the part of the route nearest current progress, so a switchback
        // that passes close to a later bend can't make progress jump ahead.
        let projection = geometry.project(Coordinate(fix.coordinate),
                                          near: s.path.count > 1 ? s.routeProgressMeters : nil,
                                          within: 60)
        if projection.offset <= 60, projection.along > s.routeProgressMeters {
            s.routeProgressMeters = min(projection.along, geometry.length)
        }

        // Detour recording (A/05).
        if var detour = s.detours.last, detour.endedAt == nil, detour.lastResumedAt != nil {
            if let last = detour.points.last {
                detour.distanceMeters += fix.distance(from: last.location)
                let rise = fix.altitude - last.altitude
                if rise > 2, fix.verticalAccuracy >= 0, fix.verticalAccuracy < 15 { detour.climbMeters += rise }
            }
            detour.points.append(point)
            s.detours[s.detours.count - 1] = detour
        }

        session = s

        // Checkpoints.
        for checkpoint in trail.checkpoints where !s.reachedCheckpoints.contains(checkpoint.index) {
            if fix.distance(from: checkpoint.coordinate.location) <= checkpointRadius + min(fix.horizontalAccuracy, 15) {
                reach(checkpoint)
            }
        }

        // A GPS-only trail has no route to be off.
        if trail.isMapped { evaluateOffRoute(offset: projection.offset, accuracy: fix.horizontalAccuracy) }
        evaluateRestrictions(near: fix)

        fixesSinceSave += 1
        if fixesSinceSave >= 5 { persist() }
    }

    private func reach(_ checkpoint: Checkpoint) {
        guard var s = session else { return }
        s.reachedCheckpoints.append(checkpoint.index)
        var unlocked: Quest?
        for i in s.quests.indices where s.quests[i].checkpointIndex == checkpoint.index && s.quests[i].state == .locked {
            if s.quests[i].requirements.allSatisfy(\.isAutomatic) {
                s.quests[i].state = .completed
            } else {
                s.quests[i].state = .available
                unlocked = s.quests[i]
            }
        }
        session = s
        hapticEvent += 1
        if let unlocked {
            show(.questAvailable(unlocked), for: .seconds(12))
        } else {
            show(.checkpointReached(checkpoint), for: .seconds(6))
        }
        persist()
    }

    private func evaluateOffRoute(offset: CLLocationDistance, accuracy: CLLocationAccuracy) {
        if offset > offRouteThreshold, accuracy <= 30 {
            consecutiveOffRouteFixes += 1
        } else if offset < backOnRouteThreshold {
            consecutiveOffRouteFixes = 0
            if isOffRoute {
                isOffRoute = false
                if case .offRoute = banner { banner = nil }
            }
        }
        offRouteMeters = Int(offset.rounded())
        guard consecutiveOffRouteFixes >= 3, !isOffRoute else {
            if isOffRoute, case .offRoute = banner { banner = .offRoute(meters: offRouteMeters) }
            return
        }
        isOffRoute = true
        hapticEvent += 1
        let recentlyDismissed = offRouteDismissedAt.map { Date.now.timeIntervalSince($0) < 120 } ?? false
        if activeDetour == nil, !recentlyDismissed {
            banner = .offRoute(meters: offRouteMeters)
        }
    }

    /// Warns once per approach to a restricted area. While the warning is up its
    /// distance updates; walking back out of range clears it, and it is never
    /// re-raised over another banner (e.g. a quest unlock) on every GPS fix.
    private func evaluateRestrictions(near fix: CLLocation) {
        guard environment.mapPreferences.preferences.showRestrictedAreas else { return }
        for area in trail.restrictedAreas where !dismissedRestrictions.contains(area.id) {
            let ahead = fix.distance(from: area.center.location) - area.radiusMeters
            let isShowingThisArea: Bool = {
                if case .restricted(let shown, _) = banner { return shown.id == area.id }
                return false
            }()
            if ahead <= restrictedWarningDistance {
                let aheadMeters = max(0, Int(ahead.rounded()))
                if isShowingThisArea {
                    banner = .restricted(area, aheadMeters: aheadMeters)
                } else if !warnedRestrictions.contains(area.id) {
                    warnedRestrictions.insert(area.id)
                    hapticEvent += 1
                    show(.restricted(area, aheadMeters: aheadMeters), for: nil)
                }
            } else if ahead > restrictedWarningDistance + 50 {
                // Left the area's range (with some hysteresis): clear and allow a fresh warning.
                warnedRestrictions.remove(area.id)
                if isShowingThisArea { banner = nil }
            }
        }
    }

    // MARK: - Banners

    func show(_ newBanner: TrekBanner, for duration: Duration?) {
        bannerTask?.cancel()
        banner = newBanner
        guard let duration else { return }
        bannerTask = Task { [weak self] in
            try? await Task.sleep(for: duration)
            guard !Task.isCancelled, let self, self.banner == newBanner else { return }
            self.banner = nil
        }
    }

    func dismissBanner() {
        switch banner {
        case .offRoute: offRouteDismissedAt = .now
        case .restricted(let area, _): dismissedRestrictions.insert(area.id)
        default: break
        }
        banner = nil
    }

    // MARK: - Quests

    func markQuestInProgress(_ questID: String) {
        guard var s = session, let i = s.quests.firstIndex(where: { $0.id == questID }),
              s.quests[i].state == .available else { return }
        s.quests[i].state = .inProgress
        session = s
        persist()
    }

    // MARK: - Findings (C/01–C/05)

    /// Checkpoint the explorer is at or last passed — used to label findings.
    var currentCheckpointIndex: Int? { session?.reachedCheckpoints.max() }

    @discardableResult
    func submitFinding(_ draft: FindingDraft) throws -> Finding {
        let fileName = try store.savePhoto(draft.imageData)
        let finding = Finding(
            id: UUID(), trailID: trail.id, sessionID: session?.id,
            questID: draft.quest?.id,
            checkpointIndex: draft.quest?.checkpointIndex ?? currentCheckpointIndex,
            type: draft.type, note: draft.note.trimmingCharacters(in: .whitespacesAndNewlines),
            photoFileName: fileName, capturedAt: draft.capturedAt,
            coordinate: draft.location.map { Coordinate($0.coordinate) },
            horizontalAccuracy: draft.location?.horizontalAccuracy,
            syncState: .queued,
            category: draft.category?.rawValue,
            speciesName: draft.species?.commonName,
            scientificName: draft.species?.scientificName,
            detail: draft.detail,
            count: draft.count,
            confidence: draft.species == nil ? nil : draft.confidence,
            altitude: draft.location.flatMap { $0.verticalAccuracy >= 0 ? $0.altitude : nil }
        )
        store.add(finding)
        Task { await environment.nature.checkPending() }

        if var s = session {
            s.findingIDs.append(finding.id)
            if let questID = draft.quest?.id, let i = s.quests.firstIndex(where: { $0.id == questID }),
               s.quests[i].state != .completed {
                s.quests[i].state = .submitted
            }
            session = s
            persist()
        }
        environment.sync.enqueue(.finding(finding.id))
        show(.findingSubmitted(questTitle: draft.quest?.title), for: .seconds(8))
        hapticEvent += 1
        return finding
    }

    // MARK: - Detours (A/04–A/06)

    func startDetour() {
        guard var s = session, activeDetour == nil else { return }
        let now = Date.now
        var detour = Detour(id: UUID(), startedAt: now, lastResumedAt: now)
        if let last = s.path.last { detour.points = [last] }
        s.detours.append(detour)
        session = s
        banner = nil
        persist()
    }

    func toggleDetourPause() {
        guard var s = session, var detour = activeDetour else { return }
        let now = Date.now
        if let resumed = detour.lastResumedAt {
            detour.activeSeconds += now.timeIntervalSince(resumed)
            detour.lastResumedAt = nil
        } else {
            detour.lastResumedAt = now
        }
        s.detours[s.detours.count - 1] = detour
        session = s
        persist()
    }

    /// Stops recording; the detour is then reviewed and submitted or discarded.
    func finishDetour() -> Detour? {
        guard var s = session, var detour = activeDetour else { return nil }
        let now = Date.now
        if let resumed = detour.lastResumedAt { detour.activeSeconds += now.timeIntervalSince(resumed) }
        detour.lastResumedAt = nil
        detour.endedAt = now
        s.detours[s.detours.count - 1] = detour
        session = s
        persist()
        return detour
    }

    func submitDetour(id: UUID, name: String, pathType: String) {
        guard var s = session, let i = s.detours.firstIndex(where: { $0.id == id }) else { return }
        s.detours[i].name = name
        s.detours[i].pathType = pathType
        s.detours[i].submittedAt = .now
        session = s
        persist()
        environment.sync.enqueue(.detour(session: s.id, detour: id))
    }

    func discardDetour(id: UUID) {
        guard var s = session else { return }
        s.detours.removeAll { $0.id == id }
        session = s
        persist()
    }

    // MARK: - Persistence

    private func persist() {
        fixesSinceSave = 0
        if let session { store.upsert(session) }
    }
}

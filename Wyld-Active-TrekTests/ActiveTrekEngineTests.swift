import Testing
import Foundation
import CoreLocation
@testable import Wyld_Active_Trek

@MainActor
struct RouteGeometryTests {
    let trail = SampleTrailRepository.visapur

    @Test func lengthIsPlausible() {
        let geometry = RouteGeometry(trail.route)
        // Visapur from Gaimukh Khind: 1.42 km along the OSM route.
        #expect(geometry.length > 1200 && geometry.length < 1700)
    }

    @Test func pointOnRouteHasNoOffset() {
        let geometry = RouteGeometry(trail.route)
        let projection = geometry.project(trail.route[5])
        #expect(projection.offset < 1)
        #expect(abs(projection.along - geometry.cumulative[5]) < 1)
    }

    @Test func pointOffRouteIsMeasured() {
        let geometry = RouteGeometry(trail.route)
        // ~100 m west of the second-gate junction.
        let projection = geometry.project(Coordinate(18.72760, 73.48415))
        #expect(projection.offset > 60)
    }

    @Test func switchbackPrefersSegmentNearCurrentProgress() {
        // A zig-zag: east 300 m, back west 300 m about 30 m further north, then east again.
        let route = [Coordinate(18.7000, 73.4800), Coordinate(18.7000, 73.4828),
                     Coordinate(18.70027, 73.4828), Coordinate(18.70027, 73.4800)]
        let geometry = RouteGeometry(route)
        // Walking the first leg, ~15 m north of it: the later leg is ~15 m away too.
        let p = Coordinate(18.70014, 73.4806)
        let early = geometry.project(p, near: 60, within: 60)
        #expect(early.along < 300)
        // Without a hint the nearest part wins, whichever leg that is.
        let plain = geometry.project(p)
        #expect(plain.offset <= early.offset + 0.001)
    }

    @Test func splitKeepsBothEnds() {
        let geometry = RouteGeometry(trail.route)
        let split = geometry.split(atDistance: geometry.length / 2)
        #expect(split.done.first?.latitude == trail.route.first?.latitude)
        #expect(split.ahead.last?.latitude == trail.route.last?.latitude)
        #expect(split.done.last?.latitude == split.ahead.first?.latitude)
    }
}

@MainActor
struct QuestSummaryTests {
    @Test func countsOnlyReviewedCompletions() {
        // Rajmachi: three checkpoint quests plus two open quests.
        var quests = SampleTrailRepository.rajmachi.questTemplates
        quests[0].state = .completed
        quests[1].state = .submitted
        let summary = QuestSummary(quests: quests)
        #expect(summary.completed == 1)
        #expect(summary.awaitingReview == 1)
        #expect(summary.percentText == "20% complete")
        #expect(summary.line == "1 of 5 completed · 1 awaiting review")
    }
}

@MainActor
struct TrekEngineTests {
    /// Held for the test's lifetime: the view model references it unowned, as in the app.
    private let env = AppEnvironment(storeFolder: "ActiveTrekTests-\(UUID().uuidString)")

    private func makeController(_ trail: Trail = SampleTrailRepository.visapur) -> ActiveTrekViewModel {

        let vm = env.controller(for: trail)
        // Bypass the permission-gated start() and inject a running session.
        vm.restore(TrekSession(
            id: UUID(), trailID: trail.id, startedAt: .now.addingTimeInterval(-600),
            status: .active, lastResumedAt: .now.addingTimeInterval(-600),
            routeLengthMeters: vm.geometry.length, quests: trail.questTemplates
        ))
        return vm
    }

    private func fix(_ c: Coordinate, secondsAgo: Double, altitude: Double = 500) -> CLLocation {
        CLLocation(coordinate: c.clCoordinate, altitude: altitude, horizontalAccuracy: 5,
                   verticalAccuracy: 5, timestamp: .now.addingTimeInterval(-secondsAgo))
    }

    @Test func walkingTheRouteAdvancesProgressAndCheckpoints() {
        let vm = makeController()
        let route = vm.trail.route
        for (i, c) in route.enumerated() {
            vm.handle(fix(c, secondsAgo: Double(90 - i * 5), altitude: 866 + Double(i) * 12))
        }
        let session = try! #require(vm.session)
        #expect(session.reachedCheckpoints.contains(1))
        #expect(session.reachedCheckpoints.contains(2))
        #expect(session.progressFraction > 0.9)
        #expect(session.distanceMeters > 1200)
        #expect(session.climbMeters > 20)
        // Reaching checkpoint 2 completes its GPS-only quest; the open quests stay available.
        #expect(vm.quest(id: "visapur-fort-reach-2")?.state == .completed)
        #expect(vm.quest(id: "visapur-fort-document-overlook")?.state == .available)
    }

    @Test func leavingTheRouteRaisesOffRoute() {
        let vm = makeController()
        vm.handle(fix(vm.trail.route[0], secondsAgo: 40))
        for i in 0..<4 {
            vm.handle(fix(Coordinate(18.7322 + Double(i) * 0.0002, 73.4780), secondsAgo: Double(30 - i * 5)))
        }
        #expect(vm.isOffRoute)
        if case .offRoute = vm.banner {} else { Issue.record("Expected off-route banner") }
    }

    @Test func restrictedWarningShowsOnceAndClearsWhenLeaving() {
        // The real trails carry no restricted areas, so add one beside the route for the test.
        var trail = SampleTrailRepository.visapur
        let mid = trail.route[trail.route.count / 2]
        trail.restrictedAreas = [RestrictedArea(id: "test-area", title: "Restricted area ahead", message: "Test",
                                                accessInfo: "Test", center: mid, radiusMeters: 45, affectsSegment: "1–2")]
        let vm = makeController(trail)
        let area = try! #require(vm.trail.restrictedAreas.first)
        // Approach to ~100 m from the area along a line east of it.
        let near = Coordinate(area.center.latitude, area.center.longitude + 0.0013)
        vm.handle(fix(near, secondsAgo: 30))
        guard case .restricted = vm.banner else { Issue.record("Expected restricted warning"); return }
        // Another banner replaces it; further fixes nearby must not bring the warning back.
        vm.show(.checkpointReached(vm.trail.checkpoints[0]), for: nil)
        vm.handle(fix(Coordinate(near.latitude + 0.00005, near.longitude), secondsAgo: 20))
        if case .restricted = vm.banner { Issue.record("Warning re-raised over another banner") }
        // Walk well away, come back: warned again, then leaving clears it.
        vm.dismissBanner()
        let far = Coordinate(area.center.latitude, area.center.longitude + 0.0060)
        vm.handle(fix(far, secondsAgo: 15))
        vm.handle(fix(near, secondsAgo: 10))
        guard case .restricted = vm.banner else { Issue.record("Expected a fresh warning"); return }
        vm.handle(fix(far, secondsAgo: 5))
        #expect(vm.banner == nil)
    }

    @Test func gpsOnlyTrailTracksDistanceWithoutOffRoute() {
        // A trail with just a trailhead (no mapped route), as the WYLD app builds for unmapped treks.
        var trail = SampleTrailRepository.visapur
        trail = Trail(id: "gps-only-test", name: "Test", destination: "Test", difficulty: .easy, distanceKm: 1,
                      durationText: "~1 h", summary: "", elevationGainMeters: 0, startingPoint: "", access: "",
                      heroImageName: nil, route: [trail.trailhead], checkpoints: [], specialPlaces: [],
                      restrictedAreas: [], questTemplates: [], isSampleData: true)
        #expect(!trail.isMapped)
        let vm = env.controller(for: trail)
        vm.restore(TrekSession(id: UUID(), trailID: trail.id, startedAt: .now.addingTimeInterval(-600),
                               status: .active, lastResumedAt: .now.addingTimeInterval(-600),
                               routeLengthMeters: vm.geometry.length, quests: []))
        // Walk ~600 m away from the trailhead.
        for i in 0..<7 {
            vm.handle(fix(Coordinate(trail.trailhead.latitude - Double(i) * 0.0008, trail.trailhead.longitude),
                          secondsAgo: Double(60 - i * 5)))
        }
        #expect(!vm.isOffRoute)
        #expect(vm.banner == nil)
        #expect((vm.session?.distanceMeters ?? 0) > 500)
        #expect(vm.progressFraction == 0)
    }

    @Test func pauseStopsTheClockAndEndSavesPartial() {
        let vm = makeController()
        vm.pause()
        let pausedElapsed = vm.elapsed(at: .now)
        #expect(abs(vm.elapsed(at: .now.addingTimeInterval(300)) - pausedElapsed) < 0.01)
        let ended = vm.end(complete: false)
        #expect(ended?.status == .partial)
        #expect(ended?.endedAt != nil)
    }
}

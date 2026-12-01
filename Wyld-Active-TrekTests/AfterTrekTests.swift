import Testing
import Foundation
@testable import Wyld_Active_Trek

@MainActor
struct RarityScoreTests {
    let trail = SampleTrailRepository.visapur

    private func finding() -> Finding {
        Finding(id: UUID(), trailID: trail.id, sessionID: nil, questID: nil, checkpointIndex: nil,
                type: "Wildlife", note: "", photoFileName: "x.jpg", capturedAt: .now,
                coordinate: nil, horizontalAccuracy: nil, syncState: .pendingReview)
    }

    private func quests(done: Int, submitted: Int = 0, total: Int) -> [Quest] {
        let template = trail.questTemplates[0]
        return (0..<total).map { i in
            var q = template
            q.state = i < done ? .completed : i < done + submitted ? .submitted : .available
            return q
        }
    }

    @Test func tierBoundaries() {
        #expect(RarityTier(score: 0) == .common)
        #expect(RarityTier(score: 19) == .common)
        #expect(RarityTier(score: 20) == .uncommon)
        #expect(RarityTier(score: 40) == .rare)
        #expect(RarityTier(score: 59) == .rare)
        #expect(RarityTier(score: 60) == .epic)
        #expect(RarityTier(score: 80) == .legendary)
        #expect(RarityTier(score: 100) == .legendary)
        #expect(RarityTier.allCases.map(\.gems) == [1, 2, 3, 4, 5])
    }

    @Test func emptyEasyTrekIsCommon() {
        let score = RarityScore.compute(findings: [], quests: [], achievements: [], difficulty: .easy)
        #expect(score.total == 3)
        #expect(score.tier == .common)
    }

    @Test func reportedFindsCountHalf() {
        let score = RarityScore.compute(findings: (0..<3).map { _ in finding() }, quests: [],
                                        achievements: [], difficulty: .easy)
        #expect(score.discoveries == 6) // 3 × 4 / 2
    }

    @Test func discoveriesAreCapped() {
        let score = RarityScore.compute(findings: (0..<50).map { _ in finding() }, quests: [],
                                        achievements: [], difficulty: .easy)
        #expect(score.discoveries == 40)
    }

    @Test func questsScoreShareCompletedWithSubmittedAtHalf() {
        let score = RarityScore.compute(findings: [], quests: quests(done: 3, total: 4),
                                        achievements: [], difficulty: .easy)
        #expect(score.quests == 19) // 25 × 3/4 = 18.75
        let pending = RarityScore.compute(findings: [], quests: quests(done: 2, submitted: 2, total: 4),
                                          achievements: [], difficulty: .easy)
        #expect(pending.quests == 19) // 25 × 3/4
    }

    @Test func achievementsAndChallenge() {
        let score = RarityScore.compute(findings: [], quests: [], achievements: ["a", "b", "c", "d", "e"],
                                        difficulty: .hard)
        #expect(score.achievements == 20)
        #expect(score.challenge == 15)
        #expect(score.total == 35)
        #expect(score.lines.map(\.maximum).reduce(0, +) == 100)
    }

    @Test func fullTrekReachesRare() {
        let score = RarityScore.compute(findings: (0..<3).map { _ in finding() },
                                        quests: quests(done: 4, total: 4),
                                        achievements: ["First trek with WYLD", "First fort"],
                                        difficulty: .easy)
        #expect(score.total == 6 + 25 + 10 + 3)
        #expect(score.tier == .rare)
    }

    @Test func firstTrekAchievements() {
        var session = TrekSession.fixture(trailID: trail.id)
        session.endedAt = Calendar.current.date(from: DateComponents(year: 2026, month: 7, day: 12))
        let titles = RarityScore.achievements(for: session, trail: trail, earlier: [])
        #expect(titles == ["First trek with WYLD", "First fort", "First monsoon trek of the season"])

        var later = session
        later.distanceMeters = session.distanceMeters + 100
        let second = RarityScore.achievements(for: later, trail: trail, earlier: [(session, trail)])
        #expect(second == ["Longest trek so far"])
    }

    @Test func boardingPassCodes() {
        #expect(Trail.code(for: "Visapur") == "VSP")
        #expect(Trail.code(for: "Malavli") == "MLV")
        #expect(Trail.code(for: "Rajmachi") == "RJM")
        #expect(trail.startPlace == "Malavli")
        #expect(trail.shortDestination == "Visapur")
    }
}

private extension TrekSession {
    static func fixture(trailID: String) -> TrekSession {
        TrekSession(id: UUID(), trailID: trailID, startedAt: .now, status: .completed,
                    accumulatedActiveSeconds: 3600, distanceMeters: 5500, climbMeters: 150,
                    routeLengthMeters: 2500, quests: [])
    }
}

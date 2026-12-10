import Foundation
import SwiftUI

// MARK: - Rarity

/// Card tiers from "Rarity from YOUR trek" (Figma · 06 · Adventure Card).
/// Common 0–19 · Uncommon 20–39 · Rare 40–59 · Epic 60–79 · Legendary 80–100.
enum RarityTier: Int, CaseIterable, Comparable, Sendable {
    case common, uncommon, rare, epic, legendary

    init(score: Int) {
        switch score {
        case ..<20: self = .common
        case ..<40: self = .uncommon
        case ..<60: self = .rare
        case ..<80: self = .epic
        default: self = .legendary
        }
    }

    static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }

    var title: String {
        switch self {
        case .common: "Common"
        case .uncommon: "Uncommon"
        case .rare: "Rare"
        case .epic: "Epic"
        case .legendary: "Legendary"
        }
    }

    var range: ClosedRange<Int> {
        switch self {
        case .common: 0...19
        case .uncommon: 20...39
        case .rare: 40...59
        case .epic: 60...79
        case .legendary: 80...100
        }
    }

    /// Filled diamonds out of five on the stub, so rarity never relies on colour alone.
    var gems: Int { rawValue + 1 }

    /// `rarity/ink` — stamp, stub type and gems follow the card's rarity
    /// (sampled from the stamp matrix in Figma).
    var ink: Color {
        switch self {
        case .common: Color(hex: 0x1B1916)
        case .uncommon: Color(hex: 0x12653D)
        case .rare: Color(hex: 0x193982)
        case .epic: Color(hex: 0x552682)
        case .legendary: Color(hex: 0x9D6E17)
        }
    }

    /// Glow behind the revealed card.
    var glow: Color {
        switch self {
        case .common: Color(hex: 0xC9C4BA)
        case .uncommon: Color(hex: 0x4FC383)
        case .rare: Color(hex: 0x4F7DFF)
        case .epic: Color(hex: 0xA273FF)
        case .legendary: Color(hex: 0xF2C14E)
        }
    }

    /// "RARE · SCORE 48" line under the card.
    var gradeText: Color {
        switch self {
        case .common: Color(hex: 0xE4DFD6)
        case .uncommon: Color(hex: 0x9EE8BC)
        case .rare: Color(hex: 0x9CC4FF)
        case .epic: Color(hex: 0xCDB4FF)
        case .legendary: Color(hex: 0xFFE08A)
        }
    }

    /// Holographic card stock (Rare is the Figma gradient; other tiers shift its hue).
    var foil: [Color] {
        let hex: [UInt32] = switch self {
        case .common: [0xB9B3A8, 0xE6E1D8, 0xC9C3B8, 0xA49E94, 0xE9E4DB]
        case .uncommon: [0x6FBF8E, 0xC6EBC0, 0x9AD9B4, 0x5FAE83, 0xD3F0C8]
        case .rare: [0x7C83F0, 0x9FD4F5, 0xC4B4F5, 0x6FA3F2, 0xB5ECF5]
        case .epic: [0x9A6FE8, 0xE0B4F2, 0xC79AF5, 0x8C62E0, 0xF2C4EC]
        case .legendary: [0xE3B24A, 0xFBE5A0, 0xF5CF6E, 0xD9A13C, 0xFFF0C2]
        }
        return hex.map { Color(hex: $0) }
    }

    /// Rare and above tilt slightly with the phone (motion spec step 5).
    var tiltsWithPhone: Bool { self >= .rare }
}

/// Transparent, repeatable score out of 100. Nothing is random.
struct RarityScore: Equatable, Sendable {
    struct Line: Equatable, Sendable, Identifiable {
        var id: String { title }
        let title: String
        let points: Int
        let maximum: Int
        let detail: String
    }

    let discoveries: Int
    let quests: Int
    let achievements: Int
    let challenge: Int
    let achievementTitles: [String]
    let findCount: Int
    let questsDone: Int
    let questsTotal: Int
    let difficulty: TrailDifficulty

    var total: Int { min(100, discoveries + quests + achievements + challenge) }
    var tier: RarityTier { RarityTier(score: total) }

    var lines: [Line] {
        [
            Line(title: "Discoveries", points: discoveries, maximum: 40,
                 detail: findCount == 0
                    ? "No finds logged on this trek."
                    : "\(findCount) \(findCount == 1 ? "find" : "finds"). Named finds score by how rare they are here; unnamed ones count half."),
            Line(title: "Quests", points: quests, maximum: 25,
                 detail: "\(questsDone) of \(questsTotal) completed. Quests waiting for review count half."),
            Line(title: "Achievements", points: achievements, maximum: 20,
                 detail: achievementTitles.isEmpty ? "None this time." : achievementTitles.joined(separator: " · ")),
            Line(title: "Trail challenge", points: challenge, maximum: 15,
                 detail: "\(difficulty.rawValue) trail."),
        ]
    }

    /// Points for a find with no rarity yet (unnamed, or not checked offline): half a common one.
    /// Named finds score by their rarity from the public records (common 4 … legendary 12).
    static let pointsPerFind = 4
    static let pointsPerAchievement = 5

    static func compute(findings: [Finding], quests: [Quest], achievements: [String],
                        difficulty: TrailDifficulty) -> RarityScore {
        let discoveryPoints = min(40, findings.reduce(0) { $0 + ($1.rarity?.points ?? pointsPerFind / 2) })

        let done = quests.filter { $0.state == .completed }.count
        let waiting = quests.filter { $0.state == .submitted }.count
        let questPoints = quests.isEmpty ? 0
            : Int((25 * (Double(done) + 0.5 * Double(waiting)) / Double(quests.count)).rounded())

        let challenge = switch difficulty {
        case .easy: 3
        case .moderate: 8
        case .hard: 15
        }

        return RarityScore(
            discoveries: discoveryPoints, quests: questPoints,
            achievements: min(20, achievements.count * pointsPerAchievement), challenge: challenge,
            achievementTitles: achievements, findCount: findings.count,
            questsDone: done, questsTotal: quests.count, difficulty: difficulty)
    }

    /// Firsts and milestones, judged against the explorer's earlier completed treks.
    static func achievements(for session: TrekSession, trail: Trail,
                             earlier: [(session: TrekSession, trail: Trail?)]) -> [String] {
        var titles: [String] = []
        let calendar = Calendar.current
        let date = session.endedAt ?? session.startedAt
        func isMonsoon(_ d: Date) -> Bool { (6...9).contains(calendar.component(.month, from: d)) }

        if earlier.isEmpty { titles.append("First trek with WYLD") }
        if trail.isFort, !earlier.contains(where: { $0.trail?.isFort == true }) {
            titles.append("First fort")
        }
        if isMonsoon(date), !earlier.contains(where: {
            let d = $0.session.endedAt ?? $0.session.startedAt
            return isMonsoon(d) && calendar.component(.year, from: d) == calendar.component(.year, from: date)
        }) {
            titles.append("First monsoon trek of the season")
        }
        if let longest = earlier.map(\.session.distanceMeters).max(), session.distanceMeters > longest {
            titles.append("Longest trek so far")
        }
        return titles
    }
}

// MARK: - Trail wording

extension Trail {
    var isFort: Bool { destination.localizedCaseInsensitiveContains("fort") }

    /// "Visapur Fort" → "Visapur".
    var shortDestination: String { destination.replacingOccurrences(of: " Fort", with: "") }

    /// Where the trek starts, for cards and stamps: the trek's meet point ("Malavli station" → "Malavli").
    var startPlace: String {
        if let meet = TrekCatalog.facts(id)?.meetPoint {
            return meet.replacingOccurrences(of: " station", with: "")
        }
        let last = startingPoint.split(separator: ",").last.map(String.init) ?? startingPoint
        return last.trimmingCharacters(in: .whitespaces)
            .replacingOccurrences(of: " village", with: "")
            .replacingOccurrences(of: " roadside", with: "")
    }

    var genre: String {
        if isFort { return "Fort" }
        if destination.localizedCaseInsensitiveContains("valley") { return "Valley" }
        return "Trail"
    }

    /// Three-letter code in the boarding-pass style ("Visapur" → "VSP").
    static func code(for name: String) -> String {
        let letters = name.uppercased().filter(\.isLetter)
        guard let first = letters.first else { return "---" }
        let consonants = letters.dropFirst().filter { !"AEIOU".contains($0) }
        return String(([first] + consonants).prefix(3))
    }
}

// MARK: - Ticket content

/// Everything the boarding pass and the Adventure Card show, computed from the
/// explorer's own trek. Nothing here is sample data.
struct TicketContent {
    let trail: Trail
    let session: TrekSession
    let scheduled: ScheduledTrek?
    let ticketNumber: Int
    let score: RarityScore
    let isAvailableOffline: Bool

    var tier: RarityTier { score.tier }
    var date: Date { session.endedAt ?? session.startedAt }
    /// The planned start (boarding pass), or the actual start for an unplanned trek.
    var passDate: Date { scheduled?.date ?? session.startedAt }
    var numberText: String { String(format: "№ %03d", ticketNumber) }
    var questsText: String { "\(score.questsDone) / \(score.questsTotal)" }
    /// True when at least two fixes had a usable vertical accuracy (otherwise the climb is unknown, not zero).
    var hasRecordedAltitude: Bool {
        session.path.filter { $0.verticalAccuracy >= 0 && $0.verticalAccuracy < 15 }.count >= 2
    }
    var climbText: String { hasRecordedAltitude ? "+\(Int(session.climbMeters.rounded())) m" : "—" }
    var distanceText: String { WyldFormat.distance(session.distanceMeters) }
    var durationText: String { WyldFormat.duration(session.accumulatedActiveSeconds) }
    var crewText: String { scheduled?.crewName ?? "Solo" }

    var season: String {
        switch Calendar.current.component(.month, from: date) {
        case 6...9: "monsoon"
        case 10...11: "post-monsoon"
        case 12, 1, 2: "winter"
        default: "summer"
        }
    }

    var subtitle: String { "\(trail.startPlace) · Sahyadri · \(season)" }
    var artImageName: String { "ticket_art_\(trail.id)" }

    static func make(session: TrekSession, trail: Trail, store: TrekStore,
                     trails: any TrailProviding) -> TicketContent {
        let completed = store.sessions
            .filter { $0.status == .completed }
            .sorted { ($0.endedAt ?? $0.startedAt) < ($1.endedAt ?? $1.startedAt) }
        let number = (completed.firstIndex { $0.id == session.id } ?? completed.count) + 1
        let earlier = completed
            .filter { $0.id != session.id && ($0.endedAt ?? $0.startedAt) <= (session.endedAt ?? .now) }
            .map { (session: $0, trail: trails.trail(id: $0.trailID)) }

        let findings = session.findingIDs.compactMap(store.finding(id:))
        let score = RarityScore.compute(
            findings: findings, quests: session.quests,
            achievements: RarityScore.achievements(for: session, trail: trail, earlier: earlier)
                + (findings.contains { $0.natureCheck?.isNotable == true } ? ["Notable sighting"] : []),
            difficulty: trail.difficulty)
        return TicketContent(
            trail: trail, session: session,
            scheduled: session.scheduledTrekID.flatMap(store.scheduledTrek(id:)),
            ticketNumber: number, score: score,
            isAvailableOffline: store.isDownloaded(trail.id))
    }
}

// MARK: - Review

/// TN/01 · Tell the next explorer. One per finished trek, stored on the device
/// and sent through the sync outbox.
struct TrekReview: Codable, Identifiable, Equatable, Sendable {
    enum Rating: String, Codable, CaseIterable, Identifiable, Sendable {
        case rough, okay, good, great, wow
        var id: String { rawValue }
        var title: String { rawValue.capitalized }
    }

    var id: UUID { sessionID }
    let sessionID: UUID
    let trailID: String
    var rating: Rating?
    /// The explorer's own logged finds they confirm seeing.
    var confirmedFindingIDs: [UUID]
    /// Community-documented discoveries on this trail they also saw.
    var seenDiscoveryIDs: [String]
    /// "+ Something else" — free text.
    var otherSightings: [String]
    var note: String
    var createdAt: Date

    var isEmpty: Bool {
        rating == nil && confirmedFindingIDs.isEmpty && seenDiscoveryIDs.isEmpty
            && otherSightings.isEmpty && note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}

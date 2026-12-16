import SwiftUI

// Everything the after-trek screens show, taken from one recorded Active Trek
// session. This is the only bridge between the Active Trek module (live tracking)
// and the After Trek screens (review → reveal → card → Wrapped): nothing here is
// sample data except the crew, which is labelled as simulated wherever it shows.
final class TrekRecord: Hashable, Identifiable {
    let trail: Trail
    let session: TrekSession
    let findings: [Finding]
    /// Drives the live Adventure Card (same numbers, ticket №, rarity score).
    let content: TicketContent
    /// Group trek crew (other members, SIMULATED positions/stats).
    let crew: [CrewMember]

    var id: UUID { session.id }

    init(trail: Trail, session: TrekSession, findings: [Finding], content: TicketContent, crew: [CrewMember]) {
        self.trail = trail
        self.session = session
        self.findings = findings
        self.content = content
        self.crew = crew
    }

    static func == (l: TrekRecord, r: TrekRecord) -> Bool {
        l.session.id == r.session.id && l.findings.map(\.id) == r.findings.map(\.id) && l.session.status == r.session.status
    }
    func hash(into h: inout Hasher) { h.combine(session.id) }

    /// Reads the session back from the store so it includes everything saved since.
    static func make(session: TrekSession, trail: Trail, env: AppEnvironment, crew: [CrewMember]) -> TrekRecord {
        let session = env.store.session(id: session.id) ?? session
        let findings = session.findingIDs.compactMap(env.store.finding(id:))
        let content = TicketContent.make(session: session, trail: trail, store: env.store, trails: env.trails)
        return TrekRecord(trail: trail, session: session, findings: findings, content: content, crew: crew)
    }

    // MARK: Numbers

    var score: RarityScore { content.score }
    var tier: RarityTier { content.tier }
    /// XP is the rarity score ×10, so it has the same transparent breakdown.
    var xp: Int { score.total * 10 }
    var xpLines: [(title: String, xp: Int, detail: String)] {
        score.lines.map { ($0.title, $0.points * 10, $0.detail) }
    }

    var distanceMeters: Double { session.distanceMeters }
    var activeSeconds: TimeInterval { session.elapsed(at: session.endedAt ?? .now) }

    /// Elevation is only trusted from fixes with a usable vertical accuracy.
    /// `nil` when the phone never had a usable altitude (same rule as the Adventure Card).
    var climbMeters: Double? { content.hasRecordedAltitude ? session.climbMeters : nil }
    var highestAltitude: Double? {
        content.hasRecordedAltitude
            ? session.path.filter { $0.verticalAccuracy >= 0 && $0.verticalAccuracy < 15 }.map(\.altitude).max()
            : nil
    }

    var checkpointsReached: Int { session.reachedCheckpoints.count }
    var checkpointsTotal: Int { trail.checkpoints.count }
    var reachedCheckpointNames: [String] {
        trail.checkpoints.filter { session.reachedCheckpoints.contains($0.index) }.map(\.name)
    }

    var quests: [Quest] { session.quests }
    var questsCompleted: Int { quests.filter { $0.state == .completed }.count }
    var questsSubmitted: Int { quests.filter { $0.state == .submitted }.count }

    var detoursRecorded: Int { session.detours.filter { $0.submittedAt != nil }.count }

    // MARK: Field guide

    enum FieldGroup: String, CaseIterable {
        case flora = "Plants & flowers"
        case fauna = "Animals & birds"
        case places = "Places & features"
    }

    func findings(in group: FieldGroup) -> [Finding] {
        findings.filter { Self.group(of: $0) == group }
    }

    static func group(of finding: Finding) -> FieldGroup {
        switch finding.type {
        case FindingType.plant.rawValue: .flora
        case FindingType.wildlife.rawValue: .fauna
        default: .places
        }
    }

    /// "Malabar whistling thrush" — the species, feature or note, else the finding type.
    static func label(of finding: Finding) -> String {
        if finding.speciesName != nil || finding.category != nil { return finding.displayName }
        let note = finding.note.trimmingCharacters(in: .whitespacesAndNewlines)
        if !note.isEmpty { return note }
        return finding.type ?? "Find"
    }

    // MARK: Text

    var distanceText: String { WyldFormat.distance(distanceMeters) }
    var durationText: String { WyldFormat.duration(activeSeconds) }
    var climbText: String? { climbMeters.map { "+\(Int($0.rounded())) m" } }
    var dateText: String { (session.endedAt ?? session.startedAt).formatted(.dateTime.day().month(.abbreviated).year()) }
    /// A labelled estimate (average stride 0.75 m), never shown as a measurement.
    var stepsEstimate: Int { Int((distanceMeters / 0.75).rounded()) }

    /// The card tier as My Journey's rarity.
    var rarity: Rarity {
        switch tier {
        case .common: .common
        case .uncommon: .uncommon
        case .rare: .rare
        case .epic: .epic
        case .legendary: .legendary
        }
    }
}

// MARK: - Crew from a plan

extension TrekPlan {
    /// Other people on this trek, from the plan ("You, Aarav, Neha · all accepted"
    /// or "You + 2"). Empty for a solo trek.
    var crewMembers: [CrewMember] {
        if let detail = crewDetail {
            let names = detail.components(separatedBy: " · ").first ?? detail
            return CrewMember.crew(named: names.components(separatedBy: ","))
        }
        let extra = Int(crewLabel.filter(\.isNumber)) ?? 0
        return CrewMember.crew(named: (0..<extra).map { "Crew member \($0 + 1)" })
    }
}

// MARK: - Ticket

extension CompletedTrek {
    /// A ticket filed from a real trek. The string fields mirror the record so the
    /// existing My Journey stacks, recap and Wrapped keep working unchanged.
    init(record: TrekRecord, trek: Trek, isPartial: Bool) {
        let altitude = record.highestAltitude.map { "\(Int($0.rounded()).formatted()) m" }
        let open = record.quests.first { $0.state != .completed }
        self.init(
            id: "\(trek.id)-\(record.session.id.uuidString.prefix(8))",
            name: trek.name,
            shortName: trek.name.components(separatedBy: " ").first ?? trek.name,
            ticketImage: "",
            backImage: nil,
            rarity: record.rarity,
            date: record.dateText,
            distance: record.distanceText,
            duration: record.durationText,
            climb: record.climbText,
            climbFloors: Int(((record.climbMeters ?? 0) / 3).rounded()),
            highestPoint: altitude.map { "\(record.trail.destination), \($0)" } ?? "Not recorded",
            questsDone: record.questsCompleted,
            questsTotal: record.quests.count,
            quests: record.quests.map(\.title),
            nextQuest: open.map { $0.title.lowercased() } ?? "",
            findsTrekID: trek.id,
            finds: record.findings.map(TrekRecord.label(of:)),
            rarestFind: "",
            steps: record.stepsEstimate.formatted(),
            isPartial: isPartial
        )
        self.record = record
    }
}

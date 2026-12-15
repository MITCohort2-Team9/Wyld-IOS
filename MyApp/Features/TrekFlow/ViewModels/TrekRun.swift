import SwiftUI
import Observation

// State of one trek from Start trek until it's filed. Lives in AppState so leaving the trek
// (‹ on the active screen) keeps the timer, quests and findings.
@Observable
final class TrekRun: Identifiable {
    // Where the person is in the flow: trekking, review, make it yours, reveal, card, wrapped.
    enum Stage: Hashable { case trek, review, personalize, reveal, card, wrapped }

    let id = UUID()
    // Updated when the crew is changed on the pass (Just me / Group trek, crew names).
    var pass: TrekPlan
    var stage: Stage = .trek
    // Start trek has been tapped on the trail card (the trek is running or paused).
    var hasStarted = false

    // Timer — sample start 1 h 24 m ago so the numbers match Figma (A/02).
    var startedAt = Date.now.addingTimeInterval(-84 * 60)
    var pausedAt: Date?
    var isPaused: Bool { pausedAt != nil }

    var quests = TrekQuestItem.samples
    var findingIDs: [UUID] = []

    // Review (TN/01)
    var rating = "Great"
    var selectedFinds: Set<String> = ["review-find-karvi", "review-find-whistling-thrush", "review-find-blue-mormon"]
    var reviewNote = ""
    // The review's selection has been seeded from the recorded finds.
    var reviewSeeded = false

    // The ticket revealed in RV/01–04; the same one is filed to My Journey.
    var earnedTicket: CompletedTrek?
    // Photo picked in "Make it yours" (its option id), so going back shows the same choice.
    var coverChoiceID: String?
    // The trek as recorded by Active Trek (live GPS). Set when the trek ends; every
    // after-trek screen reads its numbers from here. nil only for the old sample flow.
    var record: TrekRecord?
    // Other people on this trek (from the plan). Their positions are simulated.
    var crew: [CrewMember] { pass.crewMembers }
    // The stub has been torn, so ‹ from the Adventure Card returns to the rarity reveal (RV/04).
    var revealDone = false

    init(pass: TrekPlan) { self.pass = pass }

    // Time on the trail, not counting pauses.
    func elapsed(at now: Date) -> TimeInterval { (pausedAt ?? now).timeIntervalSince(startedAt) }

    // "1h 24m".
    static func format(_ interval: TimeInterval) -> String {
        let seconds = Int(interval)
        return "\(seconds / 3600)h \(String(format: "%02d", (seconds % 3600) / 60))m"
    }

    // Pause: freezes the timer.
    func pause() { if pausedAt == nil { pausedAt = .now } }

    // Resume: moves the start time forward by the paused time.
    func resume() {
        guard let pausedAt else { return }
        startedAt = startedAt.addingTimeInterval(Date.now.timeIntervalSince(pausedAt))
        self.pausedAt = nil
    }

    // Marks a quest as submitted after its photo is sent.
    func markSubmitted(questID: String?) {
        guard let questID, let i = quests.firstIndex(where: { $0.id == questID }) else { return }
        quests[i].status = .submitted
    }

    // The ticket this trek earns. A recorded trek uses its own numbers; the old sample
    // flow (treks without any trail data) keeps the Figma sample numbers.
    func makeTicket(findings: [TrekFinding]) -> CompletedTrek {
        if let record { return CompletedTrek(record: record, trek: pass.trek, isPartial: record.session.status == .partial) }
        let trek = pass.trek
        let base = CompletedTrek.samples.first { $0.id == trek.id }
        let image = "Journey/ticket-front-\(trek.id)"
        let hasArt = UIImage(named: image) != nil
        let findNames = findings.map(\.kind)
        return CompletedTrek(
            id: "\(trek.id)-\(id.uuidString.prefix(8))",
            name: trek.name,
            shortName: trek.name.components(separatedBy: " ").first ?? trek.name,
            ticketImage: hasArt ? image : "Journey/ticket-front-visapur-fort",
            backImage: trek.id == "visapur-fort" ? "Journey/ticket-back-visapur-fort" : nil,
            rarity: base?.rarity ?? .rare,
            date: Date.now.formatted(.dateTime.day().month(.abbreviated).year()),
            distance: base?.distance ?? trek.distanceLabel,
            duration: base?.duration ?? trek.durationLabel.replacingOccurrences(of: "~", with: ""),
            climb: base?.climb ?? trek.climbValue,
            climbFloors: base?.climbFloors ?? 30,
            highestPoint: base?.highestPoint ?? trek.name,
            questsDone: base?.questsDone ?? 3,
            questsTotal: base?.questsTotal ?? 4,
            quests: base?.quests ?? TrekQuestItem.all.prefix(4).map(\.title),
            nextQuest: base?.nextQuest ?? "verify the hidden landmark",
            findsTrekID: Trek.all.contains { $0.id == trek.id } ? trek.id : "visapur-fort",
            finds: (base?.finds ?? ["Karvi in bloom", "Whistling thrush", "Blue Mormon"]) + findNames,
            rarestFind: base?.rarestFind ?? "Blue Mormon",
            steps: base?.steps ?? "7,200"
        )
    }
}

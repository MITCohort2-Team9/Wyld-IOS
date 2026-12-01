import SwiftUI
import Observation

/// A finding logged during a trek (camera chain C/01–C/04). Kept in AppState so it shows up
/// in the review screen and on the ticket.
struct TrekFinding: Identifiable, Hashable {
    let id = UUID()
    let image: UIImage
    var kind: String
    var note: String
    let questTitle: String?
    let coordinate: String
    let capturedAt: Date
}

/// One quest in the active-trek panel (sample data from Figma A/02).
struct TrekQuestItem: Identifiable, Hashable {
    enum Status: Hashable { case available(String), inProgress, locked(String), submitted }

    let id: String
    let title: String
    let line: String
    let dot: UInt32
    var status: Status
    /// Category suggested on the confirm sheet when this quest is attached.
    let suggestedKind: String

    var isLocked: Bool { if case .locked = status { return true } else { return false } }

    var statusText: String {
        switch status {
        case .available(let detail): "AVAILABLE · \(detail)"
        case .inProgress: "IN PROGRESS"
        case .locked(let detail): "LOCKED · \(detail)"
        case .submitted: "SUBMITTED · PENDING REVIEW"
        }
    }

    static let samples: [TrekQuestItem] = [
        TrekQuestItem(id: "junction", title: "Map an unclear junction",
                      line: "Photograph the fork past the second gate and mark which way to go",
                      dot: 0x1F5A8A, status: .available("CHECKPOINT 2"), suggestedKind: "Trail junction"),
        TrekQuestItem(id: "overlook", title: "Document an overlook",
                      line: "Find a viewpoint not yet in the database — photograph it",
                      dot: 0xF2C230, status: .inProgress, suggestedKind: "Viewpoint"),
        TrekQuestItem(id: "landmark", title: "Verify a hidden landmark",
                      line: "Confirm the rock-cut cistern matches its map position",
                      dot: 0x6B6357, status: .locked("REACH CHECKPOINT 3"), suggestedKind: "Other"),
    ]

    /// "All 5 quests" list (sample): the three above plus two finished ones.
    static let all: [(title: String, state: String)] = [
        ("Climb the rock-cut steps", "COMPLETED"),
        ("Find Karvi in bloom", "COMPLETED"),
        ("Map an unclear junction", "AVAILABLE · CHECKPOINT 2"),
        ("Document an overlook", "IN PROGRESS"),
        ("Verify a hidden landmark", "LOCKED · REACH CHECKPOINT 3"),
    ]
}

/// State of one trek from Start trek until it's filed. Lives in AppState so leaving the trek
/// (‹ on the active screen) keeps the timer, quests and findings.
@Observable
final class TrekRun: Identifiable {
    enum Stage: Hashable { case trek, review, reveal, card, wrapped }

    let id = UUID()
    let pass: TrekPlan
    var stage: Stage = .trek
    /// Start trek has been tapped on the trail card (the trek is running or paused).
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

    /// The ticket revealed in RV/01–04; the same one is filed to My Journey.
    var earnedTicket: CompletedTrek?
    /// The stub has been torn, so ‹ from the Adventure Card returns to the rarity reveal (RV/04).
    var revealDone = false

    init(pass: TrekPlan) { self.pass = pass }

    func elapsed(at now: Date) -> TimeInterval { (pausedAt ?? now).timeIntervalSince(startedAt) }

    static func format(_ interval: TimeInterval) -> String {
        let seconds = Int(interval)
        return "\(seconds / 3600)h \(String(format: "%02d", (seconds % 3600) / 60))m"
    }

    func pause() { if pausedAt == nil { pausedAt = .now } }

    func resume() {
        guard let pausedAt else { return }
        startedAt = startedAt.addingTimeInterval(Date.now.timeIntervalSince(pausedAt))
        self.pausedAt = nil
    }

    func markSubmitted(questID: String?) {
        guard let questID, let i = quests.firstIndex(where: { $0.id == questID }) else { return }
        quests[i].status = .submitted
    }

    /// The ticket this trek earns (sample numbers for Visapur; others use the trek's own stats).
    func makeTicket(findings: [TrekFinding]) -> CompletedTrek {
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

/// Short confirmation shown at the bottom of My Journey (ST/02).
struct JourneyToast: Identifiable, Equatable {
    let id = UUID()
    let text: String
}

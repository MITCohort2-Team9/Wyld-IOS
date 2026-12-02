import SwiftUI
import Observation

// One quest in the active-trek panel (sample data from Figma A/02).
struct TrekQuestItem: Identifiable, Hashable {
    // Where the quest is: open, started, locked, or sent for review.
    enum Status: Hashable { case available(String), inProgress, locked(String), submitted }

    let id: String
    let title: String
    let line: String
    let dot: UInt32
    var status: Status
    // Category suggested on the confirm sheet when this quest is attached.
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

    // "All 5 quests" list (sample): the three above plus two finished ones.
    static let all: [(title: String, state: String)] = [
        ("Climb the rock-cut steps", "COMPLETED"),
        ("Find Karvi in bloom", "COMPLETED"),
        ("Map an unclear junction", "AVAILABLE · CHECKPOINT 2"),
        ("Document an overlook", "IN PROGRESS"),
        ("Verify a hidden landmark", "LOCKED · REACH CHECKPOINT 3"),
    ]
}

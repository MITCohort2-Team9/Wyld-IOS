import Foundation

enum QuestState: String, Codable, Sendable {
    case locked, available, inProgress, submitted, completed

    var dotColorName: String { rawValue }
}

struct QuestRequirement: Codable, Hashable, Sendable {
    var title: String
    var detail: String
    /// Attached automatically by the app (e.g. GPS position) rather than by the explorer.
    var isAutomatic: Bool
}

struct Quest: Identifiable, Codable, Hashable, Sendable {
    let id: String
    var title: String
    var summary: String
    var detail: String
    var category: String
    /// Checkpoint that unlocks/hosts this quest. `nil` = available anywhere on the trail.
    var checkpointIndex: Int?
    var requirements: [QuestRequirement]
    var safetyNote: String?
    /// Finding type suggested when evidence is captured for this quest.
    var suggestedFindingType: String
    var contextImageName: String?
    var state: QuestState

    var statusLine: String {
        switch state {
        case .locked:
            if let checkpointIndex { return "Locked · Reach checkpoint \(checkpointIndex)" }
            return "Locked"
        case .available:
            if let checkpointIndex { return "Available · Checkpoint \(checkpointIndex)" }
            return "Available"
        case .inProgress: return "In progress"
        case .submitted: return "Submitted · awaiting review"
        case .completed: return "Completed"
        }
    }
}

struct QuestSummary: Equatable {
    let total: Int
    let completed: Int
    let awaitingReview: Int

    var fraction: Double { total == 0 ? 0 : Double(completed) / Double(total) }
    var percentText: String { "\(Int((fraction * 100).rounded()))% complete" }
    var line: String {
        var text = "\(completed) of \(total) completed"
        if awaitingReview > 0 { text += " · \(awaitingReview) awaiting review" }
        return text
    }

    init(quests: [Quest]) {
        total = quests.count
        completed = quests.filter { $0.state == .completed }.count
        awaitingReview = quests.filter { $0.state == .submitted }.count
    }
}

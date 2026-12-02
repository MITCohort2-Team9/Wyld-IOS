import SwiftUI

// Difficulty filter options.
enum ExploreDifficulty: String, CaseIterable, Identifiable, Hashable, Sendable {
    case easy, moderate, hard, expert
    var id: String { rawValue }

    var chipLabel: String {
        switch self {
        case .easy: "● Easy"
        case .moderate: "◆ Moderate"
        case .hard: "▲ Hard"
        case .expert: "▲▲ Expert"
        }
    }

    var summary: String { rawValue }

    // True when a place's level fits this option.
    func matches(_ level: ExploreLevel) -> Bool {
        switch self {
        case .easy: level == .easy
        case .moderate: level == .moderate
        case .hard: level == .hard
        case .expert: false   // no Expert trails in the designed sample data
        }
    }
}

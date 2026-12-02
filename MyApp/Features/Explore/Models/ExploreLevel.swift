import SwiftUI

// Difficulty of a place: Easy, Moderate or Hard.
enum ExploreLevel: String, Sendable {
    case easy = "Easy", moderate = "Moderate", hard = "Hard"

    var color: Color {
        switch self {
        case .easy: ExploreColor.levelEasy
        case .moderate: ExploreColor.levelModerate
        case .hard: ExploreColor.levelHard
        }
    }
}

import SwiftUI

// "Browse by type" categories.
enum ExploreExperience: String, CaseIterable, Identifiable, Hashable, Sendable {
    case waterfalls, forts, forest, lakes, viewpoints, birding
    var id: String { rawValue }

    // Chip label used in the Filters sheet and on category screens.
    var title: String {
        switch self {
        case .waterfalls: "Waterfalls"
        case .forts: "Forts & history"
        case .forest: "Forest trails"
        case .lakes: "Lakes & dams"
        case .viewpoints: "Viewpoints"
        case .birding: "Birding & wildlife"
        }
    }
}

import SwiftUI

// Trail type filter options.
enum ExploreTrailType: String, CaseIterable, Identifiable, Hashable, Sendable {
    case fort, waterfall, forest, plateau, viewpoint, lake, cave, riverGhat
    var id: String { rawValue }

    var chipLabel: String {
        switch self {
        case .fort: "Fort"
        case .waterfall: "Waterfall"
        case .forest: "Forest"
        case .plateau: "Plateau"
        case .viewpoint: "Viewpoint"
        case .lake: "Lake"
        case .cave: "Cave"
        case .riverGhat: "River & ghat"
        }
    }
}

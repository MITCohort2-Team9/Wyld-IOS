import SwiftUI

// On/off options under "More" in Filters.
enum ExploreMoreOption: String, CaseIterable, Identifiable, Hashable, Sendable {
    case accessibleNow, familyFriendly, overnight
    var id: String { rawValue }

    var title: String {
        switch self {
        case .accessibleNow: "Accessible now"
        case .familyFriendly: "Family-friendly"
        case .overnight: "Overnight trek"
        }
    }

    var subtitle: String {
        switch self {
        case .accessibleNow: "Hide trails with reported closures"
        case .familyFriendly: "Gentle grades, short climbs"
        case .overnight: "Camping or a stay on the way"
        }
    }
}

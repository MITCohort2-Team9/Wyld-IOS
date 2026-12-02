import SwiftUI

// One pass in the grid layout: scheduled or saved.
enum PassGridItem: Identifiable {
    case scheduled(TrekPlan)
    case saved(SavedTrek)

    var id: String {
        switch self {
        case .scheduled(let p): p.id.uuidString
        case .saved(let s): s.id
        }
    }
}

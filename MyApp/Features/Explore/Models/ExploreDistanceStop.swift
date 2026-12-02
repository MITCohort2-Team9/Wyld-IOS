import SwiftUI

// Stops on the distance slider.
enum ExploreDistanceStop: Int, CaseIterable, Identifiable, Sendable {
    case km10, km25, km50, km100, any
    var id: Int { rawValue }

    var label: String {
        switch self {
        case .km10: "10 km"
        case .km25: "25 km"
        case .km50: "50 km"
        case .km100: "100 km"
        case .any: "Any"
        }
    }

    var kilometres: Int? {
        switch self {
        case .km10: 10
        case .km25: 25
        case .km50: 50
        case .km100: 100
        case .any: nil
        }
    }

    var headerText: String {
        if let km = kilometres { return "Within \(km) km" }
        return "Any distance"
    }
}

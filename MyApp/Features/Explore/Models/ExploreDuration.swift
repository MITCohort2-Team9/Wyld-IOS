import SwiftUI

// Duration filter options.
enum ExploreDuration: String, CaseIterable, Identifiable, Hashable, Sendable {
    case under2, twoToFour, fourToSix, fullDay, multiDay
    var id: String { rawValue }

    var chipLabel: String {
        switch self {
        case .under2: "Under 2 h"
        case .twoToFour: "2–4 h"
        case .fourToSix: "4–6 h"
        case .fullDay: "Full day"
        case .multiDay: "Multi-day"
        }
    }

    // True when a trek of this many hours fits this option.
    func matches(hours: Double) -> Bool {
        switch self {
        case .under2: hours < 2
        case .twoToFour: hours >= 2 && hours < 4
        case .fourToSix: hours >= 4 && hours <= 6
        case .fullDay: hours > 6 && hours <= 12
        case .multiDay: hours > 12
        }
    }
}

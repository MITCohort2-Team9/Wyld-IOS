import SwiftUI

// Season filter options.
enum ExploreSeason: String, CaseIterable, Identifiable, Hashable, Sendable {
    case monsoon, winter, summer
    var id: String { rawValue }
    var chipLabel: String { rawValue.capitalized }
}

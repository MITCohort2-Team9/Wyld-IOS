import Foundation

/// The twelve interests, in the approved order. Raw values are stable keys
/// used for persistence and, later, by the Discover recommendation system.
enum InterestCategory: String, CaseIterable, Identifiable, Hashable, Codable, Sendable {
    case fortsHistory, waterfalls, forestTrails, viewpoints, lakesDams, birding
    case wildflowers, caves, nightSkies, camping, canyons, easyWalks

    var id: String { rawValue }

    var title: String {
        switch self {
        case .fortsHistory: "Forts & History"
        case .waterfalls: "Waterfalls"
        case .forestTrails: "Forest Trails"
        case .viewpoints: "Viewpoints"
        case .lakesDams: "Lakes & Dams"
        case .birding: "Birding"
        case .wildflowers: "Wildflowers"
        case .caves: "Caves"
        case .nightSkies: "Night Skies"
        case .camping: "Camping"
        case .canyons: "Canyons"
        case .easyWalks: "Easy Walks"
        }
    }

    /// SF Symbol shown only while the photo asset is missing.
    /// There are no "flower" or "cave" symbols, so the closest ones are used.
    var placeholderSymbol: String {
        switch self {
        case .fortsHistory: "building.columns"
        case .waterfalls: "water.waves"
        case .forestTrails: "tree"
        case .viewpoints: "mountain.2"
        case .lakesDams: "water.waves.and.arrow.down"
        case .birding: "binoculars"
        case .wildflowers: "camera.macro"
        case .caves: "flashlight.on.fill"
        case .nightSkies: "sparkles"
        case .camping: "tent"
        case .canyons: "mountain.2.circle"
        case .easyWalks: "figure.walk"
        }
    }

    /// Asset catalogue name of the tile photo (add one per category).
    var imageName: String { "interest_\(rawValue)" }

    /// The two onboarding pages: first six on page 1, remaining six on page 2.
    static func page(_ number: Int) -> [InterestCategory] {
        let all = Array(allCases)
        return number == 1 ? Array(all[0..<6]) : Array(all[6..<12])
    }

    static let minimumSelection = 3
}

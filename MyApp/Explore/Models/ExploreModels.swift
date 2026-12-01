import SwiftUI

// MARK: - Places

enum ExplorePlaceID: String, CaseIterable, Hashable, Codable, Sendable {
    case visapur, kaas, plusValley, devkund
    case lohagad, rajmachi, harishchandragad, sinhagad
    case kumbhe, kataldhar, zenith, andharban, bhimashankar, pawna, mulshi
}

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

/// "Explore / Destination card (Discover style)" content.
struct ExploreCardContent: Sendable {
    let tag: String          // genre tag, e.g. "Waterfall"
    let meta: String         // "Bhira · 9 km · ~4 h"
    let level: ExploreLevel
    let rating: String       // "4.6 ★"
    let photo: String        // Figma image hash
}

struct ExploreFind: Identifiable, Sendable {
    var id: String { title }
    let photo: String
    let when: String
    let title: String
    let quote: String
}

enum ExploreTrailMapStyle: Sendable {
    /// Shared illustrated map photo with route overlays.
    case photo
    /// Vector terrain (forest, water, contours) on #EEF1E8 with route overlays.
    case illustrated
}

/// "EXD · Detail" screen content.
struct ExploreDetailContent: Sendable {
    let heroTag: String
    let location: String
    let rating: String
    /// Four photos cycle on the fully wired screens; sample-data screens have one still.
    let photos: [String]
    let distance: String
    let time: String
    let climb: String
    let climbLabel: String
    let level: ExploreLevel
    let routes: [String]
    let mapStyle: ExploreTrailMapStyle
    let finds: [ExploreFind]
    /// Only Visapur, Kaas, Plus Valley and Devkund have prototype interactions beyond Back.
    let isPrototyped: Bool

    var routeCountText: String { "\(routes.count) routes" }
}

struct ExplorePlace: Identifiable, Sendable {
    let id: ExplorePlaceID
    let name: String
    let card: ExploreCardContent
    let detail: ExploreDetailContent
    // Attributes used by the Filters sheet (derived from the designed copy).
    let distanceKm: Int
    let durationHours: Double
    let trailTypes: Set<ExploreTrailType>
    let experiences: Set<ExploreExperience>
}

// MARK: - Experiences (Browse by experience / categories)

enum ExploreExperience: String, CaseIterable, Identifiable, Hashable, Sendable {
    case waterfalls, forts, forest, lakes, viewpoints, birding
    var id: String { rawValue }

    /// Chip label used in the Filters sheet and on category screens.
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

// MARK: - Collections

enum ExploreCollectionID: String, CaseIterable, Identifiable, Hashable, Sendable {
    case chaseTheMonsoon, leavingToday, bestOfSaturday, waterfallsAtFullFlow
    var id: String { rawValue }
}

struct ExploreCollection: Identifiable, Sendable {
    let id: ExploreCollectionID
    let title: String
    let carouselSubtitle: String
    let pageSubtitle: String
    let photo: String
}

/// A row on a collection screen (EX/2.x). The copy differs from the
/// destination cards, so it is stored as designed.
struct ExploreCollectionRow: Identifiable, Sendable {
    var id: ExplorePlaceID { place }
    let place: ExplorePlaceID
    let title: String
    let meta: String
    let photo: String
}

// MARK: - Filters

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

    func matches(_ level: ExploreLevel) -> Bool {
        switch self {
        case .easy: level == .easy
        case .moderate: level == .moderate
        case .hard: level == .hard
        case .expert: false   // no Expert trails in the designed sample data
        }
    }
}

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

enum ExploreSeason: String, CaseIterable, Identifiable, Hashable, Sendable {
    case monsoon, winter, summer
    var id: String { rawValue }
    var chipLabel: String { rawValue.capitalized }
}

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

struct ExploreFilters: Equatable, Sendable {
    var distance: ExploreDistanceStop = .any
    var difficulty: Set<ExploreDifficulty> = []
    var duration: Set<ExploreDuration> = []
    var trailTypes: Set<ExploreTrailType> = []
    var experiences: Set<ExploreExperience> = []
    var seasons: Set<ExploreSeason> = []
    var more: Set<ExploreMoreOption> = []

    /// Matches the Figma badge: selected chips + switched-on toggles
    /// (EX/3.1f shows "6" for 5 chips + 1 toggle; distance is not counted).
    var activeCount: Int {
        difficulty.count + duration.count + trailTypes.count + experiences.count + seasons.count + more.count
    }

    var isEmpty: Bool { self == ExploreFilters() }

    /// Seasons and "More" toggles have no matching data in the designed sample
    /// set, so they are recorded and counted but do not narrow the results.
    func matches(_ place: ExplorePlace) -> Bool {
        if let km = distance.kilometres, place.distanceKm > km { return false }
        if !difficulty.isEmpty, !difficulty.contains(where: { $0.matches(place.card.level) }) { return false }
        if !duration.isEmpty, !duration.contains(where: { $0.matches(hours: place.durationHours) }) { return false }
        if !trailTypes.isEmpty, trailTypes.isDisjoint(with: place.trailTypes) { return false }
        if !experiences.isEmpty, experiences.isDisjoint(with: place.experiences) { return false }
        return true
    }
}

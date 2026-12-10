import SwiftUI

// Field records of the living world and natural features, logged on the trail.
// Each find carries what it is, where, when and how sure the person is, so it
// is useful to people who study the area (ecologists, botanists, geologists).

// MARK: - What was found

/// The three kinds of nature finds, used for filters and grouping.
enum NatureGroup: String, CaseIterable, Identifiable, Codable, Sendable {
    case animals = "Animals"
    case plants = "Plants & fungi"
    case earth = "Rock & water"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .animals: "pawprint.fill"
        case .plants: "leaf.fill"
        case .earth: "mountain.2.fill"
        }
    }
}

enum NatureCategory: String, CaseIterable, Identifiable, Codable, Sendable {
    case bird = "Bird"
    case mammal = "Mammal"
    case reptile = "Reptile"
    case amphibian = "Frog or toad"
    case butterfly = "Butterfly or moth"
    case insect = "Insect or spider"
    case flower = "Flower or herb"
    case tree = "Tree or shrub"
    case fungus = "Fungus"
    case rock = "Rock or landform"
    case water = "Water"
    case landChange = "Landslide or erosion"

    var id: String { rawValue }

    var group: NatureGroup {
        switch self {
        case .bird, .mammal, .reptile, .amphibian, .butterfly, .insect: .animals
        case .flower, .tree, .fungus: .plants
        case .rock, .water, .landChange: .earth
        }
    }

    var systemImage: String {
        switch self {
        case .bird: "bird.fill"
        case .mammal: "pawprint.fill"
        case .reptile: "lizard.fill"
        case .amphibian: "drop.fill"
        case .butterfly: "ladybug.fill"
        case .insect: "ant.fill"
        case .flower: "camera.macro"
        case .tree: "tree.fill"
        case .fungus: "leaf.circle.fill"
        case .rock: "mountain.2.fill"
        case .water: "water.waves"
        case .landChange: "exclamationmark.triangle.fill"
        }
    }

    /// Living things are named by species and checked against the records; rock and water are described.
    var isLiving: Bool { group != .earth }

    /// Animals can be counted.
    var isCountable: Bool { group == .animals }

    /// What it was doing, or what state it was in.
    var details: [String] {
        switch self {
        case .bird: ["Perched", "Flying", "Calling", "Feeding", "Nesting"]
        case .mammal: ["Resting", "Moving", "Feeding", "Tracks or dung", "Heard only"]
        case .reptile, .amphibian: ["Resting", "Moving", "Calling", "Eggs or young"]
        case .butterfly, .insect: ["Resting", "Flying", "Feeding", "Larva or eggs"]
        case .flower: ["Flowering", "In bud", "Fruiting", "Leaves only"]
        case .tree: ["Flowering", "Fruiting", "New leaves", "Bare"]
        case .fungus: ["Fresh", "Old or drying", "Glowing at night"]
        case .rock: ["Cliff or band", "Cave or overhang", "Pinnacle", "Boulders", "Columns", "Fossil or mineral"]
        case .water: ["Spring", "Stream flowing", "Waterfall", "Pool or lake", "Dry bed"]
        case .landChange: ["Fresh landslide", "Old landslide", "Erosion gully", "Fallen trees", "Burnt ground"]
        }
    }

    /// The older single-choice type, kept so earlier screens (review, Field Notes) still group finds.
    var findingType: FindingType {
        switch self {
        case .flower, .tree, .fungus: .plant
        case .water: .water
        case .landChange: .hazard
        case .rock: .other
        default: .wildlife
        }
    }
}

/// How sure the person is about the name.
enum IDConfidence: String, CaseIterable, Identifiable, Codable, Sendable {
    case sure = "Sure"
    case likely = "Think so"
    case unsure = "Not sure"

    var id: String { rawValue }
}

// MARK: - Rarity

/// How rare a sighting is here, from how many records exist nearby.
/// Same five tiers and colours as the trek tickets.
enum SightingRarity: String, CaseIterable, Codable, Sendable, Comparable {
    case common = "Common", uncommon = "Uncommon", rare = "Rare", epic = "Epic", legendary = "Legendary"

    var color: Color {
        switch self {
        case .common: Color(hex: 0xF3EEDF)
        case .uncommon: Color(hex: 0x58D69B)
        case .rare: Color(hex: 0x6EA8FF)
        case .epic: Color(hex: 0xC27BFF)
        case .legendary: Color(hex: 0xFFCF5A)
        }
    }

    /// A darker edge so light colours (Common) still read on a light map.
    var edge: Color { Color.black.opacity(self == .common ? 0.45 : 0.25) }

    private var order: Int { Self.allCases.firstIndex(of: self) ?? 0 }
    static func < (l: Self, r: Self) -> Bool { l.order < r.order }

    func raised() -> Self { Self.allCases[min(order + 1, Self.allCases.count - 1)] }

    /// Records of this species within `NatureCheck.radiusKm`:
    /// none → Legendary, 1–4 → Epic, 5–29 → Rare, 30–199 → Uncommon, 200+ → Common.
    /// Threatened species (IUCN Vulnerable or worse) move up one tier.
    static func from(recordsNearby n: Int, iucnCode: String?) -> Self {
        let base: Self = switch n {
        case 0: .legendary
        case 1..<5: .epic
        case 5..<30: .rare
        case 30..<200: .uncommon
        default: .common
        }
        return IUCN.isThreatened(iucnCode) ? base.raised() : base
    }

    /// After-trek points for a find of this rarity (Figma: common 4).
    var points: Int {
        switch self {
        case .common: 4
        case .uncommon: 6
        case .rare: 8
        case .epic: 10
        case .legendary: 12
        }
    }
}

enum IUCN {
    static func isThreatened(_ code: String?) -> Bool { ["VU", "EN", "CR"].contains(code ?? "") }

    static func label(_ code: String?) -> String? {
        switch code {
        case "CR": "Critically Endangered"
        case "EN": "Endangered"
        case "VU": "Vulnerable"
        case "NT": "Near Threatened"
        case "LC": "Least Concern"
        case "DD": "Data Deficient"
        default: nil
        }
    }
}

/// What the public biodiversity records (GBIF) say about a sighting at its place.
struct NatureCheck: Codable, Hashable, Sendable {
    /// Records are counted within this distance of the find.
    static let radiusKm = 25

    var taxonKey: Int?
    var scientificName: String
    var recordsNearby: Int
    var lastRecordedYear: Int?
    var iucnCode: String?
    var checkedAt: Date

    var rarity: SightingRarity { .from(recordsNearby: recordsNearby, iucnCode: iucnCode) }

    /// No records nearby at all, or none for ten years or more.
    var isNotable: Bool {
        if recordsNearby == 0 { return true }
        guard let lastRecordedYear else { return false }
        return Calendar.current.component(.year, from: checkedAt) - lastRecordedYear >= 10
    }

    /// One line on why this find matters.
    var summary: String {
        let r = Self.radiusKm
        if recordsNearby == 0 {
            return "No published records within \(r) km. This could be the first for the area."
        }
        let records = recordsNearby == 1 ? "1 published record" : "\(recordsNearby.formatted()) published records"
        if isNotable, let lastRecordedYear {
            return "Not recorded within \(r) km since \(lastRecordedYear). Your photo shows it's here now."
        }
        if let lastRecordedYear {
            return "\(records) within \(r) km, most recently in \(lastRecordedYear)."
        }
        return "\(records) within \(r) km."
    }
}

// MARK: - Species

/// A species (or genus) people are likely to meet on these treks.
struct SpeciesInfo: Hashable, Identifiable, Sendable {
    let commonName: String
    let scientificName: String
    let category: NatureCategory
    /// Hunted, collected or easily disturbed: its exact spot is not shown to others.
    var isSensitive = false

    var id: String { scientificName + commonName }
}

extension Finding {
    var natureCategory: NatureCategory? { category.flatMap(NatureCategory.init(rawValue:)) }

    /// The name to show: species, feature detail, category or older type.
    var displayName: String {
        if let speciesName, !speciesName.isEmpty { return speciesName }
        if let category = natureCategory {
            if let detail, !category.isLiving { return detail }
            return category.isLiving ? "Unidentified \(category.rawValue.lowercased())" : category.rawValue
        }
        let trimmed = note.trimmingCharacters(in: .whitespacesAndNewlines)
        return type ?? (trimmed.isEmpty ? "Find" : trimmed)
    }

    var rarity: SightingRarity? { natureCheck?.rarity }

    /// Hunted, collected or threatened: keep the exact spot private when shown to others.
    var isSensitive: Bool {
        if let scientificName, SpeciesCatalog.species(scientificName: scientificName)?.isSensitive == true { return true }
        return IUCN.isThreatened(natureCheck?.iucnCode)
    }

    /// Needs a records check (living thing with a name and a place, not checked yet).
    var needsNatureCheck: Bool {
        natureCheck == nil && scientificName != nil && coordinate != nil
    }
}

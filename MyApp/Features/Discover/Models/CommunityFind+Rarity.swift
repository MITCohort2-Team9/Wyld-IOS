import SwiftUI
import CoreLocation

// How rare each "What to expect now" find is on a trek: from the number of published
// biodiversity records (GBIF) of that species within 25 km of the trail (see NatureCheck).
// Until those load, or offline, an estimate is used: everyday garden and forest-edge species
// Common; species tied to good forest, a season or a habitat Uncommon; Western Ghats
// endemics few people see Rare.
extension CommunityFind {
    var species: SpeciesInfo? { SpeciesCatalog.species(commonName: name) }

    var estimatedRarity: Rarity { Self.rarityByName[name] ?? .common }

    private static let rarityByName: [String: Rarity] = [
        // Birds
        "Crested serpent eagle": .uncommon,
        "Indian Pitta": .uncommon,
        "White-throated kingfisher": .common,
        "Shikra": .common,
        "White-cheeked barbet": .common,
        "Red-whiskered bulbul": .common,
        "Grey junglefowl": .uncommon,
        "Malabar lark": .common,
        "Little cormorant": .common,
        "Malabar whistling thrush": .uncommon,
        "Asian paradise flycatcher": .uncommon,
        // Butterflies
        "Common Rose": .common,
        "Southern Birdwing": .uncommon,
        "Crimson Rose": .common,
        "Plain Tiger": .common,
        "Common Crow": .common,
        "Common Jezebel": .common,
        "Tawny Coster": .common,
        "Common Mormon": .common,
        "Lime butterfly": .common,
        "Blue Tiger": .common,
        "Blue Mormon": .uncommon,
        // Frogs
        "Malabar gliding frog": .rare,
        "Bicoloured frog": .uncommon,
        "Indian bullfrog": .common,
        "Skittering frog": .common,
        "Fungoid frog": .uncommon,
        // Plants and flowers
        "Karvi shrubs": .common,
        "Karvi": .common,
        "Law's balsam": .rare,
        "Smithia": .common,
        "Bladderwort": .uncommon,
        "Kurdu (Celosia)": .common,
        "Ground orchid (Habenaria)": .uncommon,
        "Wild balsam": .uncommon,
        "Murdannia": .uncommon,
    ]
}

extension Rarity {
    // A darker edge so light rarity colours (Common) still read on a light map.
    var mapEdge: Color { Color.black.opacity(self == .common ? 0.45 : 0.25) }
}

extension Rarity {
    init(_ sighting: SightingRarity) { self = Rarity(rawValue: sighting.rawValue) ?? .common }
}

extension Trek {
    /// Where the records check is centred: the middle of the trail.
    var natureCentre: CLLocationCoordinate2D { pointAlongRoute(0.5) }

    func rarity(of find: CommunityFind, nature: NatureRecords) -> Rarity {
        guard let species = find.species, let check = nature.check(for: species, at: natureCentre) else {
            return find.estimatedRarity
        }
        return Rarity(check.rarity)
    }

    /// Looks up every community find of this trek in the records (a few at a time).
    func loadFindRarities(_ nature: NatureRecords) async {
        let centre = natureCentre
        await withTaskGroup(of: Void.self) { group in
            for species in Set(finds.compactMap(\.species)) {
                group.addTask { await nature.load(species, at: centre) }
            }
        }
    }
}

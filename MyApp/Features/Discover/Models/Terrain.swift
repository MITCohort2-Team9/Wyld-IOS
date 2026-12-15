import SwiftUI

// The kind of ground a trek covers; colours the pass's photo strip and the last Wrapped slide.
enum Terrain: String, Hashable, CaseIterable {
    case fort, waterfall, plateau, forest, lake, cave, peak, valley

    // Flat fill for this terrain
    var color: Color {
        switch self {
        case .fort: Color(hex: 0xB4462B)       // laterite
        case .waterfall: Color(hex: 0x1F7A78)  // monsoon teal
        case .plateau: Color(hex: 0x7A5BB5)    // wildflower violet
        case .forest: Color(hex: 0x3E6B35)     // moss
        case .lake: Color(hex: 0x3F6E8C)       // slate blue
        case .cave: Color(hex: 0x6B4A32)       // umber
        case .peak: Color(hex: 0x3A4A7A)       // dusk blue
        case .valley: Color(hex: 0x5E8A3A)     // paddy green
        }
    }

    // Behind off-white text (Wrapped): the same colour, darkened just enough for 4.5:1 where it falls short
    var textBackground: Color {
        switch self {
        case .waterfall: Color(hex: 0x1E7876)  // 4.57:1 (was 4.45)
        case .valley: Color(hex: 0x507631)     // 4.60:1 (was 3.54)
        default: color
        }
    }
}

extension Trek {
    // Terrain of each sample trek, by id
    var terrain: Terrain {
        switch id {
        case "visapur-fort", "lohagad-fort", "rajmachi-fort", "harishchandragad": .fort
        case "kumbhe-waterfall", "devkund-waterfall": .waterfall
        case "kaas-plateau": .plateau
        case "andharban": .forest
        case "plus-valley": .valley
        // TODO: set terrain (sinhagad-fort, rajgad-fort, torna-fort, tikona-fort and any new trek)
        default: .peak
        }
    }
}

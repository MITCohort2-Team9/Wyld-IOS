import SwiftUI

// How rare a completed ticket is. Sets its colour, glow and label.
enum Rarity: String, Hashable {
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

    // Opacity of the tight (r20) and wide (r60) glow layers.
    var glow: (inner: Double, outer: Double) {
        switch self {
        case .common: (0.35, 0.15)
        case .uncommon: (0.55, 0.30)
        case .rare: (0.65, 0.38)
        case .epic: (0.70, 0.42)
        case .legendary: (0.80, 0.50)
        }
    }
}

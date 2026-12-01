import SwiftUI
import UIKit

/// Colours of the vintage atlas map, sampled from the two reference images:
/// a warm paper ground, grey-beige blocks and buildings, dusty blue water,
/// sage woodland, and pins in olive and oxblood with cream centres.
/// Hex strings feed the MapLibre style JSON; the same values back SwiftUI colours.
enum AtlasPalette {
    // Ground
    static let paper = "#ECE8E0"
    static let residential = "#E4E0D7"
    static let farmland = "#E3E1D2"
    static let building = "#CECAC2"
    static let buildingEdge = "#BBB6AD"

    // Nature
    static let wood = "#BCC8AC"
    static let grass = "#CFD7C2"
    static let park = "#C8D2BA"
    static let rock = "#DAD5CA"
    static let water = "#A8BCC7"
    static let waterway = "#9AB0BD"

    // Lines
    static let road = "#FBFAF6"
    static let roadCasing = "#D2CCC1"
    static let footpath = "#8A7357"
    static let rail = "#B4AEA3"
    static let contour = "#9C8566"

    // Type
    static let label = "#5A5045"
    static let waterLabel = "#5E7A8A"
    static let labelHalo = "#ECE8E0"

    // Overlays drawn by the app
    static let routeInk = "#34332E"
    static let routeWalked = "#55703F"
    static let detour = "#B8693F"
    static let restricted = "#8B3A2E"

    // Pins (SwiftUI)
    static let olive = Color(hex: 0x5E6B3A)
    static let oxblood = Color(hex: 0x8B3A2E)
    static let oxbloodFaded = Color(hex: 0xA98A80)
    static let cream = Color(hex: 0xF6F1E6)
    static let ink = Color(hex: 0x34332E)
    static let you = Color(hex: 0x2F5470)
    static let paperColor = Color(hex: 0xECE8E0)

    static func ui(_ hex: String, alpha: CGFloat = 1) -> UIColor {
        let value = UInt32(hex.dropFirst(), radix: 16) ?? 0
        return UIColor(red: CGFloat((value >> 16) & 0xFF) / 255,
                       green: CGFloat((value >> 8) & 0xFF) / 255,
                       blue: CGFloat(value & 0xFF) / 255,
                       alpha: alpha)
    }
}

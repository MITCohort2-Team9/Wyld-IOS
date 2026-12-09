import SwiftUI
import UIKit
import CoreText

// Colours for the Explore screens (Figma Section 17), remapped onto the WYLD vintage palette.
enum ExploreColor {
    // Figma variables
    static let bgBase = Color(hex: 0xFBF6EA)            // bg/base — same cream as Discover, Community and the trail page
    static let bgRaised = Color(hex: 0xFFFCF4)                   // bg/raised
    static let textPrimary = Color(hex: 0x2B2118)        // text/primary, line/ink
    static let textSecondary = Color(hex: 0x5A4D3D)      // text/secondary
    static let textTertiary = Color(hex: 0x6E5E48)       // text/tertiary
    static let lineSeparator = Color(hex: 0xDDCFB2)      // line/separator
    static let fillSegmented = Color(hex: 0x1B1814, opacity: 0.07) // fill/segmented
    static let actionPrimaryText = Color(hex: 0x8C3A2E)  // action/primary-text
    static let statusSuccess = Color(hex: 0x56692F)      // status/success
    static let glassFill = Color.white.opacity(0.72)     // glass/fill
    static let glassRim = Color.white.opacity(0.6)       // line/glass-rim

    // Literal values used by the Explore frames
    static let sheetBackground = Color(hex: 0xFBF6EA)
    static let primaryButton = Color(hex: 0x8C3A2E)
    static let forest = Color(hex: 0x3F5A2A)
    static let schedule = Color(hex: 0x5E6B3A)
    static let toggleOff = Color(hex: 0xE2D6BD)
    static let stopInactive = Color(hex: 0x999185)
    static let searchPlaceholder = Color(hex: 0x6B736E)
    static let safariIcon = Color(hex: 0x1A1F1C)
    static let filterIcon = Color(hex: 0x1C1A17)
    static let pageDot = Color(hex: 0x1C1A17)
    static let collectionKicker = Color(hex: 0xD9BC7E)
    static let heart = Color(hex: 0xA23B33)

    // Detail screen ("EXD")
    static let detailInk = Color(hex: 0x2B2118)
    static let detailMuted = Color(hex: 0x7A6B57)
    static let detailNote = Color(hex: 0x5E5140)
    static let detailPanel = Color(hex: 0xF1E8D4)
    static let detailHairline = Color(hex: 0xE2D6BD)
    static let detailGrabber = Color(hex: 0xD2C4A6)
    static let heroFallback = Color(hex: 0x2B2118)
    static let mapIllustrationBackground = Color(hex: 0xEFE6D0)
    static let downloadFill = Color(hex: 0xE6E4CC)
    static let knowBeforeFill = Color(hex: 0xF4E4C4)
    static let knowBeforeText = Color(hex: 0x8B5A1E)

    // Difficulty pills / level text
    static let levelEasy = Color(hex: 0x5E7A3A)
    static let levelModerate = Color(hex: 0xA06D24)
    static let levelHard = Color(hex: 0x8C3A2E)
}


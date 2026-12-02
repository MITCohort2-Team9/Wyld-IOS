import SwiftUI
import UIKit
import CoreText

// Colours for the Explore screens (Figma Section 17 variables and values).
enum ExploreColor {
    // Figma variables
    static let bgBase = Color(hex: 0xF4EFE4)            // bg/base
    static let bgRaised = Color.white                    // bg/raised
    static let textPrimary = Color(hex: 0x1B1814)        // text/primary, line/ink
    static let textSecondary = Color(hex: 0x4D463D)      // text/secondary
    static let textTertiary = Color(hex: 0x6B6357)       // text/tertiary
    static let lineSeparator = Color(hex: 0xD8CFBF)      // line/separator
    static let fillSegmented = Color(hex: 0x1B1814, opacity: 0.07) // fill/segmented
    static let actionPrimaryText = Color(hex: 0xB83220)  // action/primary-text
    static let statusSuccess = Color(hex: 0x2E7A39)      // status/success
    static let glassFill = Color.white.opacity(0.72)     // glass/fill
    static let glassRim = Color.white.opacity(0.6)       // line/glass-rim

    // Literal values used by the Explore frames
    static let sheetBackground = Color(hex: 0xFBF8F2)
    static let primaryButton = Color(hex: 0xB83220)
    static let forest = Color(hex: 0x244C35)
    static let schedule = Color(hex: 0x376B49)
    static let toggleOff = Color(hex: 0xE3E3E3)
    static let stopInactive = Color(hex: 0x999185)
    static let searchPlaceholder = Color(hex: 0x6B736E)
    static let safariIcon = Color(hex: 0x1A1F1C)
    static let filterIcon = Color(hex: 0x1C1A17)
    static let pageDot = Color(hex: 0x1C1A17)
    static let collectionKicker = Color(hex: 0xF2C230)
    static let heart = Color(hex: 0xE0464E)

    // Detail screen ("EXD")
    static let detailInk = Color(hex: 0x171717)
    static let detailMuted = Color(hex: 0x858585)
    static let detailNote = Color(hex: 0x5F5F5F)
    static let detailPanel = Color(hex: 0xF5F5F3)
    static let detailHairline = Color(hex: 0xE7E7E7)
    static let detailGrabber = Color(hex: 0xD9D9D9)
    static let heroFallback = Color(hex: 0x1E2A22)
    static let mapIllustrationBackground = Color(hex: 0xEEF1E8)
    static let downloadFill = Color(hex: 0xDCE9DF)
    static let knowBeforeFill = Color(hex: 0xFBF1E2)
    static let knowBeforeText = Color(hex: 0x9A5B00)

    // Difficulty pills / level text
    static let levelEasy = Color(hex: 0x2F8F5B)
    static let levelModerate = Color(hex: 0xC27C0E)
    static let levelHard = Color(hex: 0xC0392B)
}


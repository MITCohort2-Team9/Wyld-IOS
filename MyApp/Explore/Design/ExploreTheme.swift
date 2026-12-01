import SwiftUI
import UIKit
import CoreText

// MARK: - Explore design tokens
// Values come from the Figma file "MID FIDILITY", page "HIGH-FIDELITY REDESIGN — REVIEW",
// Section 17 · Explore (variables `bg/base`, `text/primary`, … plus literal values
// used by the Explore frames). `Color(hex:)` is the shared helper defined in
// MyApp/Components/ColorHex.swift and is reused here on purpose.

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

// MARK: - Fonts
// Figma uses SF Pro plus three Google Fonts (SIL Open Font License):
// Anek Latin (GS/Display L, GS/Title S) and Martian Mono (GS/Stamp, slider labels)
// reuse the static fonts MyApp already bundles and registers in MyApp-Info.plist
// (AnekLatin-ExtraBold/-Bold, MartianMono-Medium/-SemiBold; licences in FontLicenses/).
// Inter (one placeholder label) is not in MyApp, so Explore bundles the official
// variable Inter (Resources/Fonts, OFL) and registers it at runtime — no Info.plist change.

enum ExploreFont {
    private static let wght = 0x7767_6874  // 'wght'

    /// Registers the bundled Inter once, for this process only.
    static let registerOnce: Void = {
        guard let url = Bundle.main.url(forResource: "Inter", withExtension: "ttf") else { return }
        CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
    }()

    /// Anek Latin — ExtraBold (800) or Bold (700).
    static func anek(_ size: CGFloat, weight: CGFloat) -> Font {
        .custom(weight >= 800 ? "AnekLatin-ExtraBold" : "AnekLatin-Bold", fixedSize: size)
    }

    /// Martian Mono — SemiBold (600) or Medium (500).
    static func martian(_ size: CGFloat, weight: CGFloat) -> Font {
        .custom(weight >= 600 ? "MartianMono-SemiBold" : "MartianMono-Medium", fixedSize: size)
    }

    /// Inter — Regular = 400 (variable font, weight set through the 'wght' axis).
    static func inter(_ size: CGFloat, weight: CGFloat = 400) -> Font {
        _ = registerOnce
        let descriptor = UIFontDescriptor(fontAttributes: [
            .name: "Inter-Regular",
            UIFontDescriptor.AttributeName(rawValue: kCTFontVariationAttribute as String): [wght: weight]
        ])
        return Font(UIFont(descriptor: descriptor, size: size))
    }

    // Named Figma text styles
    static let displayL = anek(34, weight: 800)          // GS/Display L (tracking −0.17)
    static let titleS = anek(20, weight: 700)            // GS/Title S
    static let stamp = martian(11, weight: 600)          // GS/Stamp (tracking 0.66, uppercase)
}

// MARK: - Shared modifiers

extension View {
    /// Figma shadow → SwiftUI. SwiftUI's radius ≈ the SVG feGaussianBlur stdDeviation.
    func exploreShadow(opacity: Double, radius: CGFloat, y: CGFloat) -> some View {
        shadow(color: .black.opacity(opacity), radius: radius, x: 0, y: y)
    }
}

/// Image from Explore.xcassets by Figma image hash (first 10 hex chars of the SHA-1).
struct ExplorePhoto: View {
    let hash: String

    var body: some View {
        Image("explore_\(hash)")
            .resizable()
            .scaledToFill()
    }
}

/// Fills its frame with a photo cropped like Figma's `object-cover`, without
/// letting the image's intrinsic size widen the layout.
struct ExploreCoverPhoto: View {
    let hash: String

    var body: some View {
        Color.clear
            .overlay { ExplorePhoto(hash: hash) }
            .clipped()
    }
}

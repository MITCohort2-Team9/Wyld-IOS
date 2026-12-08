import SwiftUI
import UIKit
import CoreText

// Design tokens for Section 14 · Active Trek, remapped onto the WYLD vintage palette
// (parchment, cream, sepia, olive, forest brown, charcoal ink, antique gold, burgundy).

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }
}

enum WyldColor {
    // Backgrounds
    static let bgBase = Color(hex: 0xF3EAD7)          // bg/base
    static let bgSurface = Color(hex: 0xFBF6EA)       // bg/surface
    static let bgRaised = Color(hex: 0xFFFCF4)                // bg/raised

    // Text
    static let textPrimary = Color(hex: 0x2B2118)     // text/primary
    static let textSecondary = Color(hex: 0x5A4D3D)   // text/secondary
    static let textTertiary = Color(hex: 0x6E5E48)    // text/tertiary
    static let textOnPhoto = Color.white              // text/on-photo

    // Lines & fills
    static let lineInk = Color(hex: 0x2B2118)         // line/ink
    static let lineSeparator = Color(hex: 0xDDCFB2)   // line/separator
    static let lineGlassRim = Color.white.opacity(0.6) // line/glass-rim
    static let glassFill = Color.white.opacity(0.72)  // glass/fill
    static let fillGrabber = Color(hex: 0x6B6357, opacity: 0.45) // fill/grabber
    static let fillSegmented = Color(hex: 0x2B2118, opacity: 0.07) // fill/segmented

    // Map
    static let routeMain = Color(hex: 0x3F5A2A)       // route/main
    static let mapRecorded = Color(hex: 0x7A2E2E)     // map/recorded
    static let bandViewpoint = Color(hex: 0x24304F)   // band/viewpoint
    static let userLocation = Color(hex: 0x1A73E8)
    static let tabActive = Color(hex: 0x3F5A2A)

    // Accent & status
    static let accentYellow = Color(hex: 0xC9A55A)    // accent/yellow
    static let onYellow = Color(hex: 0x1B1814)        // accent/on-yellow
    static let statusSuccess = Color(hex: 0x56692F)   // status/success
    static let statusSuccessSoft = Color(hex: 0xE4E6CF)
    static let statusInfo = Color(hex: 0x3E5A6B)
    static let statusInfoSoft = Color(hex: 0xDFE4E3)
    static let statusWarning = Color(hex: 0x8B5A1E)
    static let statusWarningSoft = Color(hex: 0xF3E2C0)
    static let rewardViolet = Color(hex: 0x6B4A2A)    // reward/violet
    static let rewardVioletSoft = Color(hex: 0xEBDDC2) // reward/violet-soft

    // Actions
    static let actionPrimary = Color(hex: 0x8C3A2E)   // action/primary
    static let actionLedge = Color(hex: 0x3B2F22)     // action/ledge
    static let actionPrimaryText = Color(hex: 0x8C3A2E) // action/primary-text
    static let actionDangerSoft = Color(hex: 0xF2DDD3)
}

// MARK: - Fonts

/// Bundled variable fonts (SIL Open Font License, see Fonts/OFL-*.txt).
enum WyldFontFamily: String, CaseIterable {
    case anekLatin = "AnekLatin"
    case martianMono = "MartianMono"
    /// Adventure Card and boarding pass display type (variable, wght 400–900).
    case playfairDisplay = "PlayfairDisplay"
    /// Adventure Card subtitle line (static Regular).
    case instrumentSerif = "InstrumentSerif"
}

enum FontRegistrar {
    private static var postScriptNames: [WyldFontFamily: String] = [:]
    private static var didRegister = false

    static func registerBundledFonts() {
        guard !didRegister else { return }
        didRegister = true
        for family in WyldFontFamily.allCases {
            guard let url = Bundle.main.url(forResource: family.rawValue, withExtension: "ttf") else { continue }
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
            if let descriptors = CTFontManagerCreateFontDescriptorsFromURL(url as CFURL) as? [CTFontDescriptor],
               let first = descriptors.first,
               let name = CTFontDescriptorCopyAttribute(first, kCTFontNameAttribute) as? String {
                postScriptNames[family] = name
            }
        }
    }

    static func postScriptName(for family: WyldFontFamily) -> String? {
        registerBundledFonts()
        return postScriptNames[family]
    }
}

// MARK: - The one typeface

/// Every piece of text in WYLD is set in Old Newspaper Types (Manfred Klein).
/// All font helpers in the app route here, so swapping `name` changes the whole app.
/// Old Newspaper Types has a single weight; weight/design arguments are accepted for
/// source compatibility and ignored, so the face never changes.
enum NewspaperFont {
    static let name = "OldNewspaperTypes"

    /// Point sizes matching Apple's default text styles.
    static func size(for style: Font.TextStyle) -> CGFloat {
        switch style {
        case .extraLargeTitle2: 28
        case .extraLargeTitle: 36
        case .largeTitle: 34
        case .title: 28
        case .title2: 22
        case .title3: 20
        case .headline, .body: 17
        case .callout: 16
        case .subheadline: 15
        case .footnote: 13
        case .caption: 12
        case .caption2: 11
        @unknown default: 17
        }
    }

    /// A text style (scales with Dynamic Type).
    static func font(_ style: Font.TextStyle) -> Font {
        .custom(name, size: size(for: style), relativeTo: style)
    }

    /// An explicit size that scales with Dynamic Type relative to `style`.
    static func scaled(_ size: CGFloat, relativeTo style: Font.TextStyle = .body) -> Font {
        .custom(name, size: size, relativeTo: style)
    }

    /// An exact size (printed artefacts, fixed layouts).
    static func fixed(_ size: CGFloat) -> Font {
        .custom(name, fixedSize: size)
    }

    /// Drop-in for `Font.system(size:weight:design:)`.
    static func system(size: CGFloat, weight: Font.Weight? = nil, design: Font.Design? = nil) -> Font {
        fixed(size)
    }

    /// Drop-in for `Font.system(_:design:weight:)`.
    static func system(_ style: Font.TextStyle, design: Font.Design? = nil, weight: Font.Weight? = nil) -> Font {
        font(style)
    }

    static func textStyle(_ style: UIFont.TextStyle) -> Font.TextStyle {
        switch style {
        case .largeTitle: .largeTitle
        case .title1: .title
        case .title2: .title2
        case .title3: .title3
        case .headline: .headline
        case .subheadline: .subheadline
        case .callout: .callout
        case .footnote: .footnote
        case .caption1: .caption
        case .caption2: .caption2
        default: .body
        }
    }

    /// UIKit counterpart for navigation and tab bars.
    static func uiFont(_ size: CGFloat) -> UIFont {
        UIFont(name: name, size: size) ?? .systemFont(ofSize: size)
    }
}

extension Font {
    /// Creates a font from a bundled variable font at an exact `wght` axis value,
    /// scaled with Dynamic Type relative to `style`.
    static func wyld(_ family: WyldFontFamily, size: CGFloat, weight: CGFloat, relativeTo style: UIFont.TextStyle) -> Font {
        // Every family now renders in the one WYLD typeface.
        .custom(NewspaperFont.name, size: size, relativeTo: NewspaperFont.textStyle(style))
    }
}

extension Font {
    /// A bundled font at an exact size that does not grow with Dynamic Type.
    /// Only for printed artefacts (tickets, cards, stamps) whose layout is fixed
    /// and which are also exported as images.
    static func wyldFixed(_ family: WyldFontFamily, size: CGFloat, weight: CGFloat) -> Font {
        NewspaperFont.fixed(size)
    }
}

extension Font {
    /// Printed-artefact headline (tickets, passes, stamps): Old Newspaper Types at a
    /// fixed size when the app bundles it, else Playfair Display at `fallbackWeight`.
    static func headlineFixed(_ size: CGFloat, fallbackWeight: CGFloat = 900) -> Font {
        NewspaperFont.fixed(size * 1.08)
    }
}

enum WyldFont {
    /// Vintage headline face (Old Newspaper Types, bundled by the WYLD app). Falls
    /// back to the system serif where it isn't bundled (e.g. the standalone module).
    static func headline(_ size: CGFloat, relativeTo style: Font.TextStyle) -> Font {
        NewspaperFont.scaled(size, relativeTo: style)
    }
    /// GS/Display L — headline face 36
    static var displayL: Font { headline(36, relativeTo: .largeTitle) }
    /// GS/Title — headline face 26
    static var title: Font { headline(26, relativeTo: .title2) }
    /// GS/Title S — headline face 22
    static var titleS: Font { headline(22, relativeTo: .title3) }
    /// GS/Stat — headline face 30 (large statistics)
    static var stat: Font { headline(30, relativeTo: .title) }
    /// GS/Mono — Martian Mono Medium 12/16
    static var mono: Font { .wyld(.martianMono, size: 12, weight: 500, relativeTo: .caption1) }
    /// GS/Stamp — Martian Mono SemiBold 11/14, 6% tracking, uppercase
    static var stamp: Font { .wyld(.martianMono, size: 11, weight: 600, relativeTo: .caption2) }
}

extension View {
    /// GS/Stamp text treatment (uppercase, 0.66 pt tracking).
    func stampStyle(_ color: Color = WyldColor.textTertiary) -> some View {
        self.font(WyldFont.stamp)
            .tracking(0.66)
            .textCase(.uppercase)
            .foregroundStyle(color)
    }
}

// MARK: - Formatting

enum WyldFormat {
    static func duration(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds.rounded()))
        let h = total / 3600
        let m = (total % 3600) / 60
        if h > 0 { return "\(h)h \(m)m" }
        return "\(m)m"
    }

    /// "1 h 24 m" style used in body copy.
    static func spokenDuration(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds.rounded()))
        let h = total / 3600
        let m = (total % 3600) / 60
        return h > 0 ? "\(h) h \(m) m" : "\(m) m"
    }

    static func stopwatch(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds))
        return String(format: "%02d:%02d:%02d", total / 3600, (total % 3600) / 60, total % 60)
    }

    static func shortStopwatch(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds))
        return String(format: "%02d:%02d", total / 60, total % 60)
    }

    static func distance(_ meters: Double) -> String {
        meters >= 1000 ? String(format: "%.1f km", meters / 1000) : "\(Int(meters.rounded())) m"
    }

    static func coordinate(latitude: Double, longitude: Double) -> String {
        let ns = latitude >= 0 ? "N" : "S"
        let ew = longitude >= 0 ? "E" : "W"
        return String(format: "%.4f° %@, %.4f° %@", abs(latitude), ns, abs(longitude), ew)
    }

    static func capturedTime(_ date: Date) -> String {
        let time = date.formatted(date: .omitted, time: .shortened)
        return Calendar.current.isDateInToday(date) ? "Today, \(time)" : date.formatted(date: .abbreviated, time: .shortened)
    }
}

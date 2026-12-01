import SwiftUI
import UIKit
import CoreText

// Design tokens from the Figma file "MID-FIDILITY" → HIGH-FIDELITY REDESIGN — REVIEW
// (variables collection used by Section 14 · Active Trek).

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
    static let bgBase = Color(hex: 0xF4EFE4)          // bg/base
    static let bgSurface = Color(hex: 0xFBF8F2)       // bg/surface
    static let bgRaised = Color.white                 // bg/raised

    // Text
    static let textPrimary = Color(hex: 0x1B1814)     // text/primary
    static let textSecondary = Color(hex: 0x4D463D)   // text/secondary
    static let textTertiary = Color(hex: 0x6B6357)    // text/tertiary
    static let textOnPhoto = Color.white              // text/on-photo

    // Lines & fills
    static let lineInk = Color(hex: 0x1B1814)         // line/ink
    static let lineSeparator = Color(hex: 0xD8CFBF)   // line/separator
    static let lineGlassRim = Color.white.opacity(0.6) // line/glass-rim
    static let glassFill = Color.white.opacity(0.72)  // glass/fill
    static let fillGrabber = Color(hex: 0x6B6357, opacity: 0.45) // fill/grabber
    static let fillSegmented = Color(hex: 0x1B1814, opacity: 0.07) // fill/segmented

    // Map
    static let routeMain = Color(hex: 0x1E5B3A)       // route/main
    static let mapRecorded = Color(hex: 0x6A3FA0)     // map/recorded
    static let bandViewpoint = Color(hex: 0x24304F)   // band/viewpoint
    static let userLocation = Color(hex: 0x1A73E8)
    static let tabActive = Color(hex: 0x244C35)

    // Accent & status
    static let accentYellow = Color(hex: 0xF2C230)    // accent/yellow
    static let onYellow = Color(hex: 0x1B1814)        // accent/on-yellow
    static let statusSuccess = Color(hex: 0x2E7A39)   // status/success
    static let statusSuccessSoft = Color(hex: 0xDCEEDD)
    static let statusInfo = Color(hex: 0x1F5A8A)
    static let statusInfoSoft = Color(hex: 0xDCE8F2)
    static let statusWarning = Color(hex: 0x9A5800)
    static let statusWarningSoft = Color(hex: 0xF8E7C8)
    static let rewardViolet = Color(hex: 0x6A3FA0)    // reward/violet
    static let rewardVioletSoft = Color(hex: 0xE9DFF5) // reward/violet-soft

    // Actions
    static let actionPrimary = Color(hex: 0xB83220)   // action/primary
    static let actionLedge = Color(hex: 0x1B1814)     // action/ledge
    static let actionPrimaryText = Color(hex: 0xB83220) // action/primary-text
    static let actionDangerSoft = Color(hex: 0xF7DCD6)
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

extension Font {
    /// Creates a font from a bundled variable font at an exact `wght` axis value,
    /// scaled with Dynamic Type relative to `style`.
    static func wyld(_ family: WyldFontFamily, size: CGFloat, weight: CGFloat, relativeTo style: UIFont.TextStyle) -> Font {
        guard let name = FontRegistrar.postScriptName(for: family),
              let base = UIFont(name: name, size: size) else {
            let fallbackWeight: Font.Weight = weight >= 800 ? .heavy : weight >= 700 ? .bold : weight >= 600 ? .semibold : weight >= 500 ? .medium : .regular
            return .system(size: size, weight: fallbackWeight, design: family == .martianMono ? .monospaced : (family == .playfairDisplay || family == .instrumentSerif) ? .serif : .default)
        }
        let wghtAxis = NSNumber(value: 0x7767_6874) // 'wght'
        let descriptor = base.fontDescriptor.addingAttributes([
            UIFontDescriptor.AttributeName(rawValue: kCTFontVariationAttribute as String): [wghtAxis: NSNumber(value: Double(weight))]
        ])
        let font = UIFont(descriptor: descriptor, size: size)
        let scaled = UIFontMetrics(forTextStyle: style).scaledFont(for: font)
        return Font(scaled as CTFont)
    }
}

extension Font {
    /// A bundled font at an exact size that does not grow with Dynamic Type.
    /// Only for printed artefacts (tickets, cards, stamps) whose layout is fixed
    /// and which are also exported as images.
    static func wyldFixed(_ family: WyldFontFamily, size: CGFloat, weight: CGFloat) -> Font {
        guard let name = FontRegistrar.postScriptName(for: family),
              let base = UIFont(name: name, size: size) else {
            let fallbackWeight: Font.Weight = weight >= 800 ? .heavy : weight >= 700 ? .bold : weight >= 600 ? .semibold : weight >= 500 ? .medium : .regular
            return .system(size: size, weight: fallbackWeight, design: family == .martianMono ? .monospaced : .serif)
        }
        let wghtAxis = NSNumber(value: 0x7767_6874) // 'wght'
        let descriptor = base.fontDescriptor.addingAttributes([
            UIFontDescriptor.AttributeName(rawValue: kCTFontVariationAttribute as String): [wghtAxis: NSNumber(value: Double(weight))]
        ])
        return Font(UIFont(descriptor: descriptor, size: size) as CTFont)
    }
}

enum WyldFont {
    /// GS/Display L — Anek Latin ExtraBold 34/38
    static var displayL: Font { .wyld(.anekLatin, size: 34, weight: 800, relativeTo: .largeTitle) }
    /// GS/Title — Anek Latin Bold 24/28
    static var title: Font { .wyld(.anekLatin, size: 24, weight: 700, relativeTo: .title2) }
    /// GS/Title S — Anek Latin Bold 20/24
    static var titleS: Font { .wyld(.anekLatin, size: 20, weight: 700, relativeTo: .title3) }
    /// GS/Stat — Anek Latin Bold 28/30
    static var stat: Font { .wyld(.anekLatin, size: 28, weight: 700, relativeTo: .title1) }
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

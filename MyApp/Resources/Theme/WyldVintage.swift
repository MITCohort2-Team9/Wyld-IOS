import SwiftUI
import UIKit

// WYLD's vintage art direction: an explorer's journal, railway ephemera, antique
// maps and old newspaper layouts. One palette, one display face, one paper.
//
// Rules of thumb
// • `WyldType.display` (Old Newspaper Types) only for headlines, trek/destination
//   titles, editorial section heads, Adventure Card type and big statistics.
// • Everything people read in passing or act on (labels, buttons, body, numbers
//   in lists) stays in SF Pro / Martian Mono for readability.
// • Paper grain, rules and stamps are seasoning — one or two per screen.

// MARK: - Palette

enum WyldPalette {
    /// Aged ivory — the main paper.
    static let parchment = Color(hex: 0xF3EAD7)
    /// Warm cream — raised cards and sheets on parchment.
    static let cream = Color(hex: 0xFBF6EA)
    /// Shaded paper — wells, tracks, pressed states.
    static let paperShade = Color(hex: 0xE7DBC1)
    /// Faded sepia — secondary text, engraved lines.
    static let sepia = Color(hex: 0x8B6B45)
    /// Muted olive — success, nature, the walked route.
    static let olive = Color(hex: 0x5E6B3A)
    /// Deep forest brown — dark panels and the night journal.
    static let forestBrown = Color(hex: 0x3B2F22)
    /// Charcoal ink — primary text.
    static let ink = Color(hex: 0x2B2118)
    /// Softer ink — body copy on paper.
    static let inkSoft = Color(hex: 0x5A4D3D)
    /// Antique gold — highlights, foil, accents on dark.
    static let gold = Color(hex: 0xB08D4A)
    /// Brighter gold for text on dark backgrounds (contrast).
    static let goldLight = Color(hex: 0xD9BC7E)
    /// Muted burgundy — the occasional accent (primary actions, alerts).
    static let burgundy = Color(hex: 0x7A2E2E)
    /// The after-trek "night journal" ground.
    static let night = Color(hex: 0x1E1812)
    /// Hairlines on paper.
    static let rule = Color(hex: 0x2B2118).opacity(0.18)
}

// MARK: - Type

enum WyldType {
    /// PostScript name of Old Newspaper Types (display name "Old Newspaper Types";
    /// the PostScript name has no spaces — checked with CoreText).
    static let displayFontName = "OldNewspaperTypes"

    /// Headline face. Grows with Dynamic Type relative to `style`.
    static func display(_ size: CGFloat, relativeTo style: Font.TextStyle = .title) -> Font {
        .custom(displayFontName, size: size, relativeTo: style)
    }

    /// Headline face at a fixed size — only for printed artefacts (tickets, cards,
    /// stamps) whose layout is fixed and which are exported as images.
    static func displayFixed(_ size: CGFloat) -> Font {
        .custom(displayFontName, fixedSize: size)
    }

    /// Small caps-style label: mono, uppercase, tracked (like a printed form).
    static func label(_ size: CGFloat = 11) -> Font {
        .custom("MartianMono-SemiBold", size: size, relativeTo: .caption)
    }

    /// True once the display font is registered (UIAppFonts in MyApp-Info.plist).
    static var isDisplayFontAvailable: Bool { UIFont(name: displayFontName, size: 12) != nil }
}

extension View {
    /// Mono, uppercase, tracked label.
    func wyldLabelStyle(_ color: Color = WyldPalette.sepia, size: CGFloat = 11) -> some View {
        self.font(WyldType.label(size))
            .textCase(.uppercase)
            .tracking(size * 0.08)
            .foregroundStyle(color)
    }
}

// MARK: - Paper

/// Fine paper grain, generated once and tiled. Seeded, so it never shimmers.
enum PaperGrain {
    static let tile: UIImage = {
        let size = CGSize(width: 160, height: 160)
        let renderer = UIGraphicsImageRenderer(size: size)
        var state: UInt64 = 0x9E3779B97F4A7C15
        func rand() -> CGFloat {
            state = state &* 6364136223846793005 &+ 1442695040888963407
            return CGFloat(state >> 40) / CGFloat(1 << 24)
        }
        return renderer.image { ctx in
            for _ in 0..<2600 {
                let x = rand() * size.width, y = rand() * size.height
                let dark = rand() > 0.5
                let alpha = 0.05 + rand() * 0.10
                (dark ? UIColor.black : UIColor.white).withAlphaComponent(alpha).setFill()
                let d = 0.6 + rand() * 0.9
                ctx.fill(CGRect(x: x, y: y, width: d, height: d))
            }
            // A few longer fibres.
            for _ in 0..<26 {
                let x = rand() * size.width, y = rand() * size.height
                let path = UIBezierPath()
                path.move(to: CGPoint(x: x, y: y))
                path.addLine(to: CGPoint(x: x + rand() * 10 - 5, y: y + rand() * 3))
                UIColor(red: 0.35, green: 0.27, blue: 0.18, alpha: 0.10).setStroke()
                path.lineWidth = 0.5
                path.stroke()
            }
        }
    }()
}

/// Aged paper: parchment, grain, and a soft darkening at the edges.
struct PaperBackground: View {
    var base: Color = WyldPalette.parchment
    var grain: Double = 1

    var body: some View {
        ZStack {
            base
            Image(uiImage: PaperGrain.tile)
                .resizable(resizingMode: .tile)
                .opacity(0.55 * grain)
                .blendMode(.multiply)
            RadialGradient(colors: [.clear, WyldPalette.sepia.opacity(0.16)],
                           center: .center, startRadius: 220, endRadius: 620)
        }
        .accessibilityHidden(true)
    }
}

/// The after-trek "night journal": deep brown leather with grain and a warm lamp glow.
struct NightJournalBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0x2A2118), WyldPalette.night, Color(hex: 0x15110C)],
                           startPoint: .top, endPoint: .bottom)
            RadialGradient(colors: [WyldPalette.gold.opacity(0.12), .clear],
                           center: .init(x: 0.5, y: 0.3), startRadius: 10, endRadius: 420)
            Image(uiImage: PaperGrain.tile)
                .resizable(resizingMode: .tile)
                .opacity(0.35)
                .blendMode(.screen)
        }
        .accessibilityHidden(true)
    }
}

extension View {
    /// Places the view on aged paper that fills the screen.
    func paperBackground(_ base: Color = WyldPalette.parchment) -> some View {
        background(PaperBackground(base: base).ignoresSafeArea())
    }
}

// MARK: - Editorial pieces

/// Newspaper rule: a heavy line over a hairline.
struct EditorialRule: View {
    var color: Color = WyldPalette.ink

    var body: some View {
        VStack(spacing: 2) {
            Rectangle().fill(color).frame(height: 1.5)
            Rectangle().fill(color.opacity(0.6)).frame(height: 0.5)
        }
        .accessibilityHidden(true)
    }
}

/// Kicker + headline + rule, as at the top of a newspaper column.
struct EditorialHeader: View {
    let kicker: String
    let title: String
    var color: Color = WyldPalette.ink
    var size: CGFloat = 34

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(kicker).wyldLabelStyle(color.opacity(0.7))
            Text(title)
                .font(WyldType.display(size, relativeTo: .largeTitle))
                .foregroundStyle(color)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            EditorialRule(color: color)
        }
    }
}

/// A rubber-stamp badge: double border, mono caps, slight tilt.
struct VintageStamp: View {
    let title: String
    var subtitle: String? = nil
    var color: Color = WyldPalette.burgundy
    var angle: Double = -6

    var body: some View {
        VStack(spacing: 2) {
            Text(title)
                .font(WyldType.displayFixed(17))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.6)
            if let subtitle {
                Text(subtitle.uppercased())
                    .font(.custom("MartianMono-SemiBold", fixedSize: 7.5))
                    .tracking(0.8)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
        }
        .foregroundStyle(color)
        .padding(.horizontal, 12).padding(.vertical, 8)
        .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(color, lineWidth: 2))
        .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(color.opacity(0.7), lineWidth: 0.7).padding(3))
        .rotationEffect(.degrees(angle))
        .opacity(0.9)
        .accessibilityElement(children: .combine)
    }
}

/// Cream card with a fine ink border: a ticket or a pasted-in note on the page.
struct PaperCard<Content: View>: View {
    var padding: CGFloat = 16
    @ViewBuilder let content: Content

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(WyldPalette.cream, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(WyldPalette.rule, lineWidth: 1))
            .shadow(color: WyldPalette.ink.opacity(0.08), radius: 6, y: 3)
    }
}

/// Faint topographic contour lines, for headers and empty areas.
struct ContourLines: View {
    var color: Color = WyldPalette.sepia
    var opacity: Double = 0.18

    var body: some View {
        Canvas { context, size in
            for ring in 0..<14 {
                var path = Path()
                let r = 30 + Double(ring) * 22
                let cx = size.width * 0.78, cy = size.height * 0.2
                for i in 0...64 {
                    let a = Double(i) / 64 * 2 * .pi
                    let w = 1 + 0.10 * sin(a * 3 + Double(ring) * 0.4) + 0.05 * sin(a * 7)
                    let p = CGPoint(x: cx + cos(a) * r * w * 1.3, y: cy + sin(a) * r * w * 0.75)
                    if i == 0 { path.move(to: p) } else { path.addLine(to: p) }
                }
                context.stroke(path, with: .color(color.opacity(ring % 5 == 0 ? opacity * 1.8 : opacity)),
                               lineWidth: ring % 5 == 0 ? 1 : 0.6)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

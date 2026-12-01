import SwiftUI

/// Tokens for the dark "display case" My Journey screens (spec §2).
enum JourneyStyle {
    static let text = Color(hex: 0xF5F3EE)
    static let ink = Color(hex: 0x1B1916)
    static let laterite = Color(hex: 0xA24A2E)
    static let forest = Color(hex: 0x244C35)
    static let glass = Color.white.opacity(0.10)
    static let infoRow = Color.white.opacity(0.07)
    static let muted = Color(hex: 0xC8BFB1)

    // Light map screens
    static let mapGround = Color(hex: 0xF4EFE4)
    static let sheet = Color(hex: 0xFBF8F2)
    static let mapText = Color(hex: 0x1B1814)
    static let mapBody = Color(hex: 0x4D463D)
    static let warning = Color(hex: 0xF8E7C8)

    static let background = LinearGradient(
        stops: [
            .init(color: Color(hex: 0x2A221C), location: 0),
            .init(color: Color(hex: 0x1B1916), location: 0.6),
            .init(color: Color(hex: 0x141210), location: 1),
        ],
        startPoint: .top, endPoint: .bottom
    )

    /// Figma frames are on a 393 × 852 canvas whose status bar is 54 pt; y values in the spec
    /// are converted to "points below the top safe area" with this.
    static let canvasStatusBar: CGFloat = 54
    static func y(_ figmaY: CGFloat) -> CGFloat { figmaY - canvasStatusBar }
}

extension Date {
    /// "Sun 22 Nov" — the day format used on passes and captions.
    var journeyDay: String {
        let f = DateFormatter()
        f.setLocalizedDateFormatFromTemplate("EEEdMMM")
        return f.string(from: self).replacingOccurrences(of: ",", with: "")
    }
}

/// Bundled OFL fonts (registered in MyApp-Info.plist › UIAppFonts).
extension Font {
    static func playfair(_ size: CGFloat) -> Font { .custom("PlayfairDisplay-Bold", fixedSize: size) }
    static func anek(_ size: CGFloat, extraBold: Bool = false) -> Font {
        .custom(extraBold ? "AnekLatin-ExtraBold" : "AnekLatin-Bold", fixedSize: size)
    }
    static func martian(_ size: CGFloat, semibold: Bool = false) -> Font {
        .custom(semibold ? "MartianMono-SemiBold" : "MartianMono-Medium", fixedSize: size)
    }
}

/// Round glass button used across My Journey (white @10% by default).
struct JourneyCircleButton: View {
    let systemImage: String
    var size: CGFloat = 44
    var fill: Color = JourneyStyle.glass
    var tint: Color = JourneyStyle.text
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: size * 0.38, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: size, height: size)
                .background(fill, in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(PressScaleStyle())
        .accessibilityLabel(label)
    }
}

/// Capsule action button (Open memory, Turn over, Directions, …).
struct JourneyCapsuleButton: View {
    let title: String
    var systemImage: String? = nil
    var width: CGFloat? = nil
    var height: CGFloat = 44
    var fill: Color = JourneyStyle.laterite
    var tint: Color = .white
    var font: Font = .system(size: 15, weight: .semibold)
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let systemImage { Image(systemName: systemImage) }
                Text(title)
            }
            .font(font)
            .foregroundStyle(tint)
            .frame(maxWidth: width == nil ? .infinity : nil)
            .frame(width: width, height: height)
            .background(fill, in: Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(PressScaleStyle())
    }
}

/// Map / layers / locate column on the light map screens (DI/5.1, A/01, A/02).
struct MapControlsColumn: View {
    var body: some View {
        VStack(spacing: 0) {
            ForEach(["map", "square.3.layers.3d", "location"], id: \.self) { symbol in
                Image(systemName: symbol)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(JourneyStyle.mapText)
                    .frame(width: 45, height: 48.6)
            }
        }
        .frame(width: 45, height: 146)
        .background(.white.opacity(0.9), in: Capsule())
        .shadow(color: .black.opacity(0.12), radius: 8, y: 3)
        .accessibilityHidden(true)
    }
}

/// Sample map tile filling the screen (images have the route and markers baked in).
struct JourneyMapBackground: View {
    let image: String
    var body: some View {
        Color(JourneyStyle.mapGround)
            .overlay { Image(image).resizable().scaledToFill() }
            .clipped()
            .ignoresSafeArea()
            .accessibilityLabel("Sample map")
    }
}

/// Outer glow for a ticket in its rarity colour (r20 tight + r60 wide).
extension View {
    func rarityGlow(_ rarity: Rarity, strength: Double = 1) -> some View {
        self
            .shadow(color: rarity.color.opacity(rarity.glow.inner * strength), radius: 20)
            .shadow(color: rarity.color.opacity(rarity.glow.outer * strength), radius: 60)
    }
}

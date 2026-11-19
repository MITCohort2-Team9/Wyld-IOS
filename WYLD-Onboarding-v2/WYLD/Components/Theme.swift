import SwiftUI
import UIKit

// MARK: - WYLD design tokens
// One palette for all six onboarding screens. Screen-specific photography
// supplies most of the colour; these tokens keep UI chrome consistent.

enum WYLD {
    enum Palette {
        static let forest = Color(hex: 0x253D32)       // branding, primary actions, progress
        static let sage = Color(hex: 0xA8B58A)         // selection borders, map + icon accents
        static let cream = Color(hex: 0xF3F0E6)        // light backgrounds, text on photos
        static let charcoal = Color(hex: 0x252822)     // headings on cream
        static let mutedGrey = Color(hex: 0x777970)    // supporting text
        static let sunset = Color(hex: 0xE58B55)       // Get Started button, map markers
        static let mountainBlue = Color(hex: 0x7198BD)
        static let wildflower = Color(hex: 0xC78BCB)
        /// Splash / cinematic base: the deepest forest green, never pure black.
        static let night = Color(hex: 0x0F1A14)
    }

    enum Spacing {
        static let xxs: CGFloat = 4
        static let xs: CGFloat = 8
        static let s: CGFloat = 12
        static let m: CGFloat = 16
        static let l: CGFloat = 24
        static let xl: CGFloat = 32
        /// Horizontal screen margin shared by every onboarding screen.
        static let margin: CGFloat = 24
    }

    enum Radius {
        static let card: CGFloat = 16
        static let control: CGFloat = 14
    }

    enum Motion {
        /// Critically damped default: no overshoot for UI that the user didn't fling.
        static let standard = Animation.spring(response: 0.4, dampingFraction: 1.0)
        static let gentle = Animation.easeOut(duration: 0.5)
        static let press = Animation.easeOut(duration: 0.12)
    }
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: opacity)
    }
}

// MARK: - Full-bleed photography that never widens its parent layout

/// Fills the whole screen (including safe areas) with an image, cropped to fit.
/// Using a GeometryReader keeps a scaledToFill image from expanding the
/// parent ZStack beyond the screen width.
struct FullBleedImage: View {
    let name: String
    var scale: CGFloat = 1

    var body: some View {
        GeometryReader { geo in
            AssetImage(name: name)
                .scaledToFill()
                .frame(width: geo.size.width, height: geo.size.height)
                .scaleEffect(scale)
                .clipped()
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

// MARK: - Asset image with a safe development fallback

/// Loads a bundled image asset. If the asset hasn't been added to the asset
/// catalogue yet, shows a calm gradient instead of an empty view so layouts
/// can be reviewed. Replace every listed asset before shipping (see README).
struct AssetImage: View {
    let name: String
    var fallbackSymbol: String? = nil

    var body: some View {
        if UIImage(named: name) != nil {
            Image(name).resizable()
        } else {
            ZStack {
                LinearGradient(colors: [WYLD.Palette.forest, WYLD.Palette.sage.opacity(0.8)],
                               startPoint: .top, endPoint: .bottom)
                if let fallbackSymbol {
                    Image(systemName: fallbackSymbol)
                        .font(.system(size: 28, weight: .regular))
                        .foregroundStyle(WYLD.Palette.cream.opacity(0.8))
                }
            }
            .accessibilityHidden(true)
        }
    }
}

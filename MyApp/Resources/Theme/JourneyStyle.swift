import SwiftUI

// Colours for My Journey and the trek flow (spec §2).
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

    // Dark gradient behind the My Journey screens.
    static let background = LinearGradient(
        stops: [
            .init(color: Color(hex: 0x2A221C), location: 0),
            .init(color: Color(hex: 0x1B1916), location: 0.6),
            .init(color: Color(hex: 0x141210), location: 1),
        ],
        startPoint: .top, endPoint: .bottom
    )

    // Figma frames are 393 × 852 with a 54 pt status bar.
    static let canvasStatusBar: CGFloat = 54
    // Converts a Figma y value to points below the top safe area.
    static func y(_ figmaY: CGFloat) -> CGFloat { figmaY - canvasStatusBar }
}

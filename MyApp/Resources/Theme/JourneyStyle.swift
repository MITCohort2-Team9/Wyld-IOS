import SwiftUI

// Colours for My Journey and the trek flow (spec §2), on the WYLD vintage palette.
enum JourneyStyle {
    static let text = Color(hex: 0xF4ECDA)
    static let ink = Color(hex: 0x2B2118)
    static let laterite = Color(hex: 0x8C3A2E)
    static let forest = Color(hex: 0x3F5A2A)
    static let glass = Color.white.opacity(0.10)
    static let infoRow = Color.white.opacity(0.07)
    static let muted = Color(hex: 0xC9BA9C)

    // Light map screens
    static let mapGround = Color(hex: 0xF3EAD7)
    static let sheet = Color(hex: 0xFBF6EA)
    static let mapText = Color(hex: 0x2B2118)
    static let mapBody = Color(hex: 0x5A4D3D)
    static let warning = Color(hex: 0xF3E2C0)

    // Dark gradient behind the My Journey screens.
    static let background = LinearGradient(
        stops: [
            .init(color: Color(hex: 0x2E241A), location: 0),
            .init(color: Color(hex: 0x1E1812), location: 0.6),
            .init(color: Color(hex: 0x15110C), location: 1),
        ],
        startPoint: .top, endPoint: .bottom
    )

    // Figma frames are 393 × 852 with a 54 pt status bar.
    static let canvasStatusBar: CGFloat = 54
    // Converts a Figma y value to points below the top safe area.
    static func y(_ figmaY: CGFloat) -> CGFloat { figmaY - canvasStatusBar }
}

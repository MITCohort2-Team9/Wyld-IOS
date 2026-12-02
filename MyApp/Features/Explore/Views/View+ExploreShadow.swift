import SwiftUI
import UIKit
import CoreText

// Shadow helper for Explore.
extension View {
    // Figma shadow → SwiftUI. SwiftUI's radius ≈ the SVG feGaussianBlur stdDeviation.
    func exploreShadow(opacity: Double, radius: CGFloat, y: CGFloat) -> some View {
        shadow(color: .black.opacity(opacity), radius: radius, x: 0, y: y)
    }
}

import SwiftUI
import UIKit

// Heart glyph from the Save heart SVG, expressed in a 40×40 box.
struct ExploreHeartShape: Shape {
    // The heart outline, drawn from Figma.
    func path(in rect: CGRect) -> Path {
        let s = rect.width / 40
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: rect.minX + x * s, y: rect.minY + y * s) }
        var path = Path()
        path.move(to: p(20, 27))
        path.addCurve(to: p(12, 17.2), control1: p(20, 27), control2: p(12, 22))
        path.addCurve(to: p(16, 13), control1: p(12, 14.8), control2: p(13.8, 13))
        path.addCurve(to: p(20, 15.4), control1: p(17.6, 13), control2: p(19, 14))
        path.addCurve(to: p(24, 13), control1: p(21, 14), control2: p(22.4, 13))
        path.addCurve(to: p(28, 17.2), control1: p(26.2, 13), control2: p(28, 14.8))
        path.addCurve(to: p(20, 27), control1: p(28, 22), control2: p(20, 27))
        path.closeSubpath()
        return path
    }
}

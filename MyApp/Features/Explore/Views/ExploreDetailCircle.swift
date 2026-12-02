import SwiftUI
import UIKit

// White circle button with a back or share icon, on the detail photo.
struct ExploreDetailCircle: View {
    // Which icon to draw.
    enum Glyph { case back, share }
    let glyph: Glyph

    var body: some View {
        ZStack {
            Circle().fill(.ultraThinMaterial)
            Circle().fill(Color.white.opacity(0.85))
            Group {
                switch glyph {
                case .back: DetailBackGlyph().stroke(ExploreColor.detailInk, style: .init(lineWidth: 2, lineCap: .round, lineJoin: .round))
                case .share: DetailShareGlyph().stroke(ExploreColor.detailInk, style: .init(lineWidth: 2, lineCap: .round, lineJoin: .round))
                }
            }
        }
        .frame(width: 40, height: 40)
        .exploreShadow(opacity: 0.12, radius: 4, y: 2)
    }
}

// The back arrow, drawn from Figma.
private struct DetailBackGlyph: Shape {
    func path(in r: CGRect) -> Path {
        let s = r.width / 40
        var p = Path()
        p.move(to: CGPoint(x: r.minX + 20 * s, y: r.minY + 12 * s))
        p.addLine(to: CGPoint(x: r.minX + 12 * s, y: r.minY + 20 * s))
        p.addLine(to: CGPoint(x: r.minX + 20 * s, y: r.minY + 28 * s))
        return p
    }
}

// The share icon, drawn from Figma.
private struct DetailShareGlyph: Shape {
    func path(in r: CGRect) -> Path {
        let s = r.width / 40
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: r.minX + x * s, y: r.minY + y * s) }
        var p = Path()
        p.move(to: pt(20, 12)); p.addLine(to: pt(20, 23))
        p.move(to: pt(25, 17)); p.addLine(to: pt(20, 12)); p.addLine(to: pt(15, 17))
        p.move(to: pt(12, 21)); p.addLine(to: pt(12, 28)); p.addLine(to: pt(28, 28)); p.addLine(to: pt(28, 21))
        return p
    }
}

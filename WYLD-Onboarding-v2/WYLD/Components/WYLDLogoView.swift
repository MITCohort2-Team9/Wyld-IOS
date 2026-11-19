import SwiftUI

// MARK: - WYLD emblem as vector geometry
// The emblem is a two-peak ridgeline with a winding trail swooping beneath it
// (proportions taken from the splash / Get Started references). Built from
// Paths so it stays crisp at every scale and can be animated with trim().
// If the project already contains an official vector logo, swap
// `WYLDEmblem` for that asset and keep these shapes for the splash animation.

/// Ridgeline: left foothill → main peak (centre-left) → saddle → second peak → right foothill.
struct WYLDRidgeShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: rect.minX + w * x, y: rect.minY + h * y) }
        var p = Path()
        p.move(to: pt(0.02, 0.78))
        p.addLine(to: pt(0.24, 0.52))
        p.addQuadCurve(to: pt(0.30, 0.50), control: pt(0.27, 0.48))
        p.addLine(to: pt(0.46, 0.06))                        // main peak
        p.addQuadCurve(to: pt(0.50, 0.06), control: pt(0.48, 0.02))
        p.addLine(to: pt(0.62, 0.36))                        // saddle
        p.addLine(to: pt(0.72, 0.22))                        // second peak
        p.addQuadCurve(to: pt(0.76, 0.22), control: pt(0.74, 0.19))
        p.addLine(to: pt(0.98, 0.62))
        return p
    }
}

/// Winding trail that sweeps under the ridge, from lower-left toward the peaks.
struct WYLDTrailShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: rect.minX + w * x, y: rect.minY + h * y) }
        var p = Path()
        p.move(to: pt(0.10, 0.98))
        p.addQuadCurve(to: pt(0.52, 0.74), control: pt(0.28, 0.70))
        p.addQuadCurve(to: pt(0.90, 0.66), control: pt(0.72, 0.80))
        return p
    }
}

/// A trimmed path plus a glowing head at its current end point. `progress`
/// is animatable, so the head travels along the path while drawing it.
struct TrailWithHead: Shape {
    var base: AnyShapeBox
    var progress: CGFloat
    var headRadius: CGFloat = 3

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func path(in rect: CGRect) -> Path {
        var trimmed = base.path(in: rect).trimmedPath(from: 0, to: max(0.0001, progress))
        if progress > 0, progress < 1, let end = trimmed.currentPoint {
            trimmed.addEllipse(in: CGRect(x: end.x - headRadius, y: end.y - headRadius,
                                          width: headRadius * 2, height: headRadius * 2))
        }
        return trimmed
    }
}

/// Type-erased shape so TrailWithHead can draw either the ridge or the trail.
struct AnyShapeBox: Shape {
    private let make: @Sendable (CGRect) -> Path
    init<S: Shape>(_ shape: S) { make = { shape.path(in: $0) } }
    func path(in rect: CGRect) -> Path { make(rect) }
}

/// Static, finished emblem.
struct WYLDEmblem: View {
    var ridgeColor: Color = WYLD.Palette.cream
    var trailColor: Color = WYLD.Palette.sage
    var lineWidth: CGFloat = 5

    var body: some View {
        ZStack {
            WYLDRidgeShape()
                .stroke(ridgeColor, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round))
            WYLDTrailShape()
                .stroke(trailColor, style: StrokeStyle(lineWidth: lineWidth * 1.3, lineCap: .round))
        }
        .aspectRatio(1.6, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

/// "W Y L D" wordmark: bold geometric sans with generous tracking.
struct WYLDWordmark: View {
    var color: Color = WYLD.Palette.cream
    var size: CGFloat = 30

    var body: some View {
        Text("WYLD")
            .font(.system(size: size, weight: .semibold, design: .default))
            .kerning(size * 0.55)
            .foregroundStyle(color)
            .padding(.leading, size * 0.55) // balance trailing kerning so it centres optically
            .accessibilityLabel("WYLD")
    }
}

/// Compact horizontal logo for headers (Screens 4–6).
struct WYLDHeaderLogo: View {
    var color: Color = WYLD.Palette.forest

    var body: some View {
        HStack(spacing: 8) {
            WYLDEmblem(ridgeColor: color, trailColor: color.opacity(0.75), lineWidth: 2)
                .frame(width: 30)
            WYLDWordmark(color: color, size: 14)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("WYLD")
    }
}

/// Stacked logo for splash, About closing and Get Started.
struct WYLDStackedLogo: View {
    var color: Color = WYLD.Palette.cream
    var emblemWidth: CGFloat = 96

    var body: some View {
        VStack(spacing: 14) {
            WYLDEmblem(ridgeColor: color, trailColor: WYLD.Palette.sage)
                .frame(width: emblemWidth)
            WYLDWordmark(color: color, size: emblemWidth * 0.3)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("WYLD")
    }
}

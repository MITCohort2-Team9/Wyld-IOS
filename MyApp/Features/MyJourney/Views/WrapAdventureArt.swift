import SwiftUI

// Drawn pieces for Trek Wrapped's adventure look: topo contours, the recorded route and elevation,
// trail-sign stickers and the passport stamp. All shapes; no image assets.

// MARK: - Seeded randomness

// Small deterministic generator, so a trek's drawings never change between visits
struct WrapSeed {
    private var state: UInt64

    // Seed from a string (FNV-1a)
    init(_ text: String) {
        var h: UInt64 = 0xcbf29ce484222325
        for b in text.utf8 { h = (h ^ UInt64(b)) &* 0x100000001b3 }
        state = h == 0 ? 1 : h
    }

    // Next value in 0…1
    mutating func next() -> CGFloat {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return CGFloat(state >> 33) / CGFloat(UInt32.max >> 1)
    }
}

// MARK: - Contours

// Topographic texture: 9 wavy closed contours around three seeded summits, 1 pt at 8% of the text colour.
// It drifts slowly; with Reduce Motion it stays still.
struct ContourLayer: View {
    let seed: String
    let color: Color
    let still: Bool
    @State private var drift = false

    var body: some View {
        Canvas { context, size in
            var rng = WrapSeed(seed)
            for _ in 0..<3 {
                let center = CGPoint(x: size.width * (0.1 + 0.8 * rng.next()), y: size.height * (0.1 + 0.8 * rng.next()))
                let base = min(size.width, size.height) * (0.12 + 0.1 * rng.next())
                let phases = (rng.next() * 6.28, rng.next() * 6.28, rng.next() * 6.28)
                for ring in 0..<3 {
                    let radius = base * (1 + CGFloat(ring) * 0.65)
                    context.stroke(contour(center: center, radius: radius, phases: phases, ring: ring),
                                   with: .color(color.opacity(0.08)), lineWidth: 1)
                }
            }
        }
        .offset(y: still ? 0 : (drift ? 10 : -10))
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear {
            guard !still else { return }
            withAnimation(.easeInOut(duration: 9).repeatForever(autoreverses: true)) { drift = true }
        }
    }

    // One closed contour: a circle whose radius wobbles with three seeded waves
    private func contour(center: CGPoint, radius: CGFloat, phases: (CGFloat, CGFloat, CGFloat), ring: Int) -> Path {
        var path = Path()
        let steps = 90
        for i in 0...steps {
            let a = CGFloat(i) / CGFloat(steps) * 2 * .pi
            let wobble = 0.14 * sin(2 * a + phases.0 + CGFloat(ring) * 0.3)
                + 0.08 * sin(3 * a + phases.1) + 0.05 * sin(5 * a + phases.2)
            let r = radius * (1 + wobble)
            let p = CGPoint(x: center.x + cos(a) * r, y: center.y + sin(a) * r * 0.8)
            if i == 0 { path.move(to: p) } else { path.addLine(to: p) }
        }
        path.closeSubpath()
        return path
    }
}

// MARK: - Recorded route

// The recorded GPS route fitted into its frame: 3 pt line, a start dot and a finish flag.
// Drawn in over a second (at once with Reduce Motion).
struct RecordedRoute: View {
    let points: [TrackPoint]
    let color: Color
    let still: Bool
    @State private var drawn: CGFloat = 0

    var body: some View {
        GeometryReader { geo in
            let projected = Self.project(points, into: geo.size)
            ZStack(alignment: .topLeading) {
                Path { p in p.addLines(projected) }
                    .trim(from: 0, to: drawn)
                    .stroke(color, style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                if let start = projected.first {
                    Circle().fill(color)
                        .frame(width: 12, height: 12)
                        .overlay(Circle().strokeBorder(color.opacity(0.35), lineWidth: 6).padding(-6))
                        .position(start)
                }
                if let end = projected.last {
                    FinishFlag(color: color)
                        .frame(width: 22, height: 26)
                        .position(x: end.x + 9, y: end.y - 12)
                        .opacity(drawn >= 1 ? 1 : 0)
                }
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Map of your recorded route")
        .onAppear {
            if still { drawn = 1 } else { withAnimation(.easeInOut(duration: 1.2)) { drawn = 1 } }
        }
    }

    // Fits lat/lon into the size (keeping its shape), with an inset for the dot and flag
    static func project(_ points: [TrackPoint], into size: CGSize) -> [CGPoint] {
        let lats = points.map(\.latitude), lons = points.map(\.longitude)
        guard let minLat = lats.min(), let maxLat = lats.max(), let minLon = lons.min(), let maxLon = lons.max() else { return [] }
        let inset: CGFloat = 20
        let w = size.width - inset * 2, h = size.height - inset * 2
        let lonScale = cos(((minLat + maxLat) / 2) * .pi / 180)
        let spanX = max((maxLon - minLon) * lonScale, 1e-9), spanY = max(maxLat - minLat, 1e-9)
        let scale = min(w / spanX, h / spanY)
        let ox = inset + (w - spanX * scale) / 2, oy = inset + (h - spanY * scale) / 2
        return points.map { pt in
            CGPoint(x: ox + (pt.longitude - minLon) * lonScale * scale, y: oy + (maxLat - pt.latitude) * scale)
        }
    }
}

// Small flag on a pole for the end of the route
struct FinishFlag: View {
    let color: Color

    var body: some View {
        Canvas { context, size in
            var pole = Path()
            pole.move(to: CGPoint(x: 2, y: 0))
            pole.addLine(to: CGPoint(x: 2, y: size.height))
            context.stroke(pole, with: .color(color), lineWidth: 2)
            // Two-by-three chequered pennant
            let cw = (size.width - 3) / 3, ch = size.height * 0.55 / 2
            for row in 0..<2 {
                for col in 0..<3 {
                    let rect = CGRect(x: 3 + CGFloat(col) * cw, y: CGFloat(row) * ch, width: cw, height: ch)
                    context.fill(Path(rect), with: .color((row + col).isMultiple(of: 2) ? color : color.opacity(0.25)))
                }
            }
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Elevation profile

// Silhouette of the recorded elevation along the trek, filled from the bottom.
// With `ridgeOnly` it's just the top line, for the outline.
struct ElevationProfile: Shape {
    let altitudes: [Double]
    var ridgeOnly = false

    func path(in rect: CGRect) -> Path {
        guard altitudes.count > 1, let low = altitudes.min(), let high = altitudes.max() else { return Path() }
        let span = max(high - low, 1)
        let ridge = altitudes.enumerated().map { i, alt in
            // Lowest point keeps a 15% foot so the silhouette never vanishes
            CGPoint(x: rect.minX + rect.width * CGFloat(i) / CGFloat(altitudes.count - 1),
                    y: rect.maxY - rect.height * (0.15 + 0.85 * CGFloat((alt - low) / span)))
        }
        var path = Path()
        if ridgeOnly {
            path.addLines(ridge)
        } else {
            path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
            path.addLines([CGPoint(x: rect.minX, y: rect.maxY)] + ridge + [CGPoint(x: rect.maxX, y: rect.maxY)])
            path.closeSubpath()
        }
        return path
    }

    // Where the highest point sits, as a fraction of the width and height (for the summit flag)
    var summit: (x: CGFloat, y: CGFloat)? {
        guard altitudes.count > 1, let high = altitudes.max(), let i = altitudes.firstIndex(of: high) else { return nil }
        return (CGFloat(i) / CGFloat(altitudes.count - 1), 0)
    }

    // Evenly thins a long series to at most `limit` samples
    static func thinned(_ values: [Double], limit: Int = 160) -> [Double] {
        guard values.count > limit else { return values }
        let step = Double(values.count - 1) / Double(limit - 1)
        return (0..<limit).map { values[Int((Double($0) * step).rounded())] }
    }
}

// MARK: - Trail-sign stickers

// Wooden arrow sign on a post with the trek's name
struct WoodSign: View {
    let text: String

    var body: some View {
        VStack(spacing: 0) {
            Text(text.uppercased())
                .font(.system(size: 17, weight: .heavy))
                .tracking(1)
                .foregroundStyle(Color(hex: 0xF4EFE3))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .padding(.leading, 16).padding(.trailing, 34)
                .frame(height: 46)
                .background {
                    ArrowPlank().fill(Color(hex: 0x8B5A2B))
                        .overlay {
                            // Wood grain
                            VStack(spacing: 9) {
                                ForEach(0..<3, id: \.self) { _ in
                                    Capsule().fill(Color(hex: 0x6E431D).opacity(0.6)).frame(height: 1.5)
                                }
                            }
                            .padding(.horizontal, 12)
                            .clipShape(ArrowPlank())
                        }
                        .overlay(ArrowPlank().stroke(Color(hex: 0x5A3614), lineWidth: 2))
                }
            Rectangle().fill(Color(hex: 0x6E431D)).frame(width: 10, height: 44)
                .overlay(alignment: .top) { Circle().fill(Color(hex: 0x3B2410)).frame(width: 5, height: 5).padding(.top, 6) }
        }
        .shadow(color: .black.opacity(0.25), radius: 6, y: 4)
        .accessibilityElement()
        .accessibilityLabel("Trail sign: \(text)")
    }
}

// Plank with a pointed right end
struct ArrowPlank: Shape {
    func path(in r: CGRect) -> Path {
        let tip = min(r.height * 0.55, 26)
        var p = Path()
        p.move(to: CGPoint(x: r.minX + 4, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX - tip, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.midY))
        p.addLine(to: CGPoint(x: r.maxX - tip, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX + 4, y: r.maxY))
        p.addQuadCurve(to: CGPoint(x: r.minX + 4, y: r.minY), control: CGPoint(x: r.minX - 2, y: r.midY))
        return p
    }
}

// Summit flag: pole, waving pennant and a small cairn at the foot
struct SummitFlag: View {
    let color: Color

    var body: some View {
        Canvas { context, size in
            let poleX = size.width * 0.3
            var pole = Path()
            pole.move(to: CGPoint(x: poleX, y: 2))
            pole.addLine(to: CGPoint(x: poleX, y: size.height * 0.86))
            context.stroke(pole, with: .color(color), style: StrokeStyle(lineWidth: 3, lineCap: .round))
            var pennant = Path()
            pennant.move(to: CGPoint(x: poleX, y: 4))
            pennant.addCurve(to: CGPoint(x: size.width, y: size.height * 0.2),
                             control1: CGPoint(x: poleX + size.width * 0.25, y: -2),
                             control2: CGPoint(x: size.width * 0.75, y: size.height * 0.26))
            pennant.addCurve(to: CGPoint(x: poleX, y: size.height * 0.4),
                             control1: CGPoint(x: size.width * 0.75, y: size.height * 0.2),
                             control2: CGPoint(x: poleX + size.width * 0.25, y: size.height * 0.46))
            pennant.closeSubpath()
            context.fill(pennant, with: .color(color))
            // Cairn
            for (i, w) in [CGFloat(0.5), 0.36, 0.22].enumerated() {
                let h = size.height * 0.07
                let rect = CGRect(x: poleX - size.width * w / 2, y: size.height - h * CGFloat(i + 1) - CGFloat(i),
                                  width: size.width * w, height: h)
                context.fill(Path(roundedRect: rect, cornerRadius: h / 2), with: .color(color.opacity(0.85)))
            }
        }
        .accessibilityHidden(true)
    }
}

// Trail-marker pin with a painted blaze in the middle
struct TrailMarkerPin: View {
    let color: Color
    let blaze: Color

    var body: some View {
        ZStack {
            PinShape().fill(color)
            PinShape().stroke(blaze.opacity(0.35), lineWidth: 1.5)
            RoundedRectangle(cornerRadius: 2).fill(blaze)
                .frame(width: 14, height: 9)
                .offset(y: -8)
        }
        .shadow(color: .black.opacity(0.25), radius: 4, y: 3)
        .accessibilityHidden(true)
    }
}

// Map-pin outline: a circle that narrows to a point
struct PinShape: Shape {
    func path(in r: CGRect) -> Path {
        let radius = r.width / 2
        let center = CGPoint(x: r.midX, y: r.minY + radius)
        var p = Path()
        p.addArc(center: center, radius: radius, startAngle: .degrees(150), endAngle: .degrees(30), clockwise: false)
        p.addLine(to: CGPoint(x: r.midX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

// Compass rose: two rings, a four-point star and N
struct CompassRose: View {
    let color: Color

    var body: some View {
        ZStack {
            Circle().strokeBorder(color, lineWidth: 2)
            Circle().strokeBorder(color.opacity(0.5), lineWidth: 1).padding(8)
            RoseStar(points: 4, inner: 0.16).fill(color).padding(10)
            RoseStar(points: 4, inner: 0.16).fill(color.opacity(0.45)).rotationEffect(.degrees(45)).padding(22)
            Text("N")
                .font(.system(size: 11, weight: .heavy))
                .foregroundStyle(color)
                .offset(y: -1)
                .frame(maxHeight: .infinity, alignment: .top)
                .padding(.top, -16)
        }
        .accessibilityHidden(true)
    }
}

// Star with long points, for the compass rose
struct RoseStar: Shape {
    let points: Int
    let inner: CGFloat

    func path(in r: CGRect) -> Path {
        let c = CGPoint(x: r.midX, y: r.midY), outer = min(r.width, r.height) / 2
        var p = Path()
        for i in 0..<(points * 2) {
            let a = CGFloat(i) * .pi / CGFloat(points) - .pi / 2
            let radius = i.isMultiple(of: 2) ? outer : outer * inner
            let pt = CGPoint(x: c.x + cos(a) * radius, y: c.y + sin(a) * radius)
            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath()
        return p
    }
}

// MARK: - Passport stamp

// Round passport-style stamp: double ring, the trek's name around it and the date in the middle
struct PassportStamp: View {
    let name: String
    let date: String
    let color: Color

    var body: some View {
        let ringText = Array("✦ \(name.uppercased()) ✦ WYLD WRAPPED ")
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            ZStack {
                Circle().strokeBorder(color, lineWidth: 3)
                Circle().strokeBorder(color, lineWidth: 1.5).padding(26)
                ForEach(Array(ringText.enumerated()), id: \.offset) { i, ch in
                    Text(String(ch))
                        .font(.system(size: 10, weight: .heavy))
                        .foregroundStyle(color)
                        .offset(y: -(size / 2 - 14))
                        .rotationEffect(.degrees(Double(i) / Double(ringText.count) * 360))
                }
                VStack(spacing: 2) {
                    Text("VISITED").font(.system(size: 8, weight: .heavy)).tracking(1.2)
                    Text(date.uppercased())
                        .font(.pixel(18))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .frame(width: size - 64)
                }
                .foregroundStyle(color)
            }
            .frame(width: size, height: size)
        }
        .aspectRatio(1, contentMode: .fit)
        .rotationEffect(.degrees(-8))
        .accessibilityElement()
        .accessibilityLabel("Stamp: \(name), \(date)")
    }
}

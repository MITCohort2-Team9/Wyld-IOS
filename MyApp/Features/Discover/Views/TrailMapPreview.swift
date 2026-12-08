import SwiftUI

// Illustrated trail map on the trail page: paper, forest, water, roads and the chosen route.
// It's a drawing, not real map data: each trek gets the same random layout every time.
struct TrailMapPreview: View {
    let routeCount: Int
    let selected: Int
    var seed: UInt64 = 7

    // Palette taken from the reference plan
    private let paper = Color(hex: 0xEFEFEB)
    private let street = Color(hex: 0xF8F8F6)
    private let block = Color(hex: 0xDCDCD8)
    private let building = Color(hex: 0xC8C8C3)
    private let park = Color(hex: 0xCFDCC6)
    private let parkEdge = Color(hex: 0xB9CCAE)
    private let tree = Color(hex: 0x86A57A)
    private let water = Color(hex: 0xC3D1D9)
    private let waterEdge = Color(hex: 0xA9BCC7)
    private let routeDark = Color(hex: 0x2E3A31)
    private let routeGreen = Color(hex: 0x7FA36D)

    var body: some View {
        Canvas { ctx, size in
            var rng = MapSeededGenerator(seed: seed)
            let w = size.width, h = size.height
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(paper))

            // 1 · Village blocks (lower-left), each split into a few buildings
            let cell: CGFloat = 26
            var y: CGFloat = h * 0.42
            while y < h + cell {
                var x: CGFloat = -cell * 0.5
                while x < w * 0.62 {
                    let bw = cell * CGFloat.random(in: 0.7...1.3, using: &rng)
                    let bh = cell * CGFloat.random(in: 0.6...1.0, using: &rng)
                    let r = CGRect(x: x, y: y, width: bw, height: bh)
                    ctx.fill(Path(roundedRect: r, cornerRadius: 2), with: .color(block))
                    let parts = Int.random(in: 1...3, using: &rng)
                    for p in 0..<parts {
                        let pw = (bw - 4) / CGFloat(parts) - 1.5
                        let br = CGRect(x: r.minX + 2 + CGFloat(p) * (pw + 1.5), y: r.minY + 2, width: pw, height: bh * CGFloat.random(in: 0.45...0.8, using: &rng))
                        ctx.fill(Path(br), with: .color(building))
                    }
                    x += bw + 5
                }
                y += cell * 0.85 + 5
            }

            // 2 · Forest / park masses with tree texture (upper-left and right)
            let forests: [Path] = [
                blob(center: CGPoint(x: w * 0.2, y: h * 0.18), rx: w * 0.26, ry: h * 0.22, rng: &rng),
                blob(center: CGPoint(x: w * 0.82, y: h * 0.62), rx: w * 0.22, ry: h * 0.34, rng: &rng),
            ]
            for f in forests {
                ctx.fill(f, with: .color(park))
                ctx.stroke(f, with: .color(parkEdge), lineWidth: 1)
                let b = f.boundingRect
                for _ in 0..<90 {
                    let p = CGPoint(x: CGFloat.random(in: b.minX...b.maxX, using: &rng), y: CGFloat.random(in: b.minY...b.maxY, using: &rng))
                    guard f.contains(p) else { continue }
                    let d = CGFloat.random(in: 2.5...6, using: &rng)
                    ctx.fill(Path(ellipseIn: CGRect(x: p.x - d / 2, y: p.y - d / 2, width: d, height: d)), with: .color(tree.opacity(Double.random(in: 0.25...0.6, using: &rng))))
                }
            }

            // 3 · River
            var river = Path()
            river.move(to: CGPoint(x: w * 0.55, y: -10))
            river.addCurve(to: CGPoint(x: w * 0.68, y: h + 10), control1: CGPoint(x: w * 0.45, y: h * 0.35), control2: CGPoint(x: w * 0.8, y: h * 0.6))
            ctx.stroke(river, with: .color(waterEdge), style: StrokeStyle(lineWidth: 13, lineCap: .round))
            ctx.stroke(river, with: .color(water), style: StrokeStyle(lineWidth: 10, lineCap: .round))

            // 4 · Roads
            var road = Path()
            road.move(to: CGPoint(x: -10, y: h * 0.38))
            road.addCurve(to: CGPoint(x: w + 10, y: h * 0.2), control1: CGPoint(x: w * 0.35, y: h * 0.44), control2: CGPoint(x: w * 0.7, y: h * 0.12))
            ctx.stroke(road, with: .color(street), style: StrokeStyle(lineWidth: 7, lineCap: .round))
            var lane = Path()
            lane.move(to: CGPoint(x: w * 0.3, y: h + 10))
            lane.addLine(to: CGPoint(x: w * 0.36, y: h * 0.4))
            ctx.stroke(lane, with: .color(street), style: StrokeStyle(lineWidth: 4, lineCap: .round))

            // 5 · Routes (placeholder geometry)
            let routes = TrailMapGeometry.routes(in: size).map(\.path)
            let start = TrailMapGeometry.start(in: size)
            let summit = TrailMapGeometry.summit(in: size)
            let count = min(routeCount, routes.count)
            for i in 0..<count where i != selected {
                ctx.stroke(routes[i], with: .color(routeDark.opacity(0.35)), style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [5, 5]))
            }
            if selected < count {
                ctx.stroke(routes[selected], with: .color(routeGreen), style: StrokeStyle(lineWidth: 13, lineCap: .round, lineJoin: .round))
                ctx.stroke(routes[selected], with: .color(routeDark), style: StrokeStyle(lineWidth: 7, lineCap: .round, lineJoin: .round))
            }

            // 6 · Start + summit markers
            for (pt, r) in [(start, CGFloat(6)), (summit, CGFloat(7))] {
                let rect = CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2)
                ctx.fill(Path(ellipseIn: rect), with: .color(.white))
                ctx.stroke(Path(ellipseIn: rect), with: .color(routeDark), lineWidth: 2.5)
            }
        }
        .animation(.snappy, value: selected)
        .accessibilityLabel("Illustrated trail map, sample routes")
    }

    // Soft irregular closed shape.
    private func blob(center: CGPoint, rx: CGFloat, ry: CGFloat, rng: inout MapSeededGenerator) -> Path {
        let n = 9
        var pts: [CGPoint] = []
        for i in 0..<n {
            let a = Double(i) / Double(n) * 2 * .pi
            let k = CGFloat.random(in: 0.78...1.12, using: &rng)
            pts.append(CGPoint(x: center.x + CGFloat(cos(a)) * rx * k, y: center.y + CGFloat(sin(a)) * ry * k))
        }
        var p = Path()
        for i in 0..<n {
            let p0 = pts[i], p1 = pts[(i + 1) % n]
            let mid = CGPoint(x: (p0.x + p1.x) / 2, y: (p0.y + p1.y) / 2)
            if i == 0 { p.move(to: CGPoint(x: (pts[n - 1].x + p0.x) / 2, y: (pts[n - 1].y + p0.y) / 2)) }
            p.addQuadCurve(to: mid, control: p0)
        }
        p.closeSubpath()
        return p
    }
}

// The placeholder route curves on the illustrated map, shared by the drawing, the route
// labels and the "What to expect now" pins so they all line up.
enum TrailMapGeometry {
    // One route: a cubic curve from a to b.
    struct Curve {
        let a: CGPoint, c1: CGPoint, c2: CGPoint, b: CGPoint

        var path: Path {
            var p = Path()
            p.move(to: a)
            p.addCurve(to: b, control1: c1, control2: c2)
            return p
        }

        // The point a fraction t (0…1) of the way along the curve.
        func point(at t: CGFloat) -> CGPoint {
            let u = 1 - t
            let x = u * u * u * a.x + 3 * u * u * t * c1.x + 3 * u * t * t * c2.x + t * t * t * b.x
            let y = u * u * u * a.y + 3 * u * u * t * c1.y + 3 * u * t * t * c2.y + t * t * t * b.y
            return CGPoint(x: x, y: y)
        }
    }

    static func start(in size: CGSize) -> CGPoint { CGPoint(x: size.width * 0.14, y: size.height * 0.84) }
    static func summit(in size: CGSize) -> CGPoint { CGPoint(x: size.width * 0.76, y: size.height * 0.3) }

    static func routes(in size: CGSize) -> [Curve] {
        let w = size.width, h = size.height
        let start = start(in: size), summit = summit(in: size)
        return [
            Curve(a: start, c1: CGPoint(x: w * 0.36, y: h * 0.78), c2: CGPoint(x: w * 0.52, y: h * 0.36), b: summit),
            Curve(a: start, c1: CGPoint(x: w * 0.2, y: h * 0.42), c2: CGPoint(x: w * 0.46, y: h * 0.18), b: summit),
            Curve(a: summit, c1: CGPoint(x: w * 0.9, y: h * 0.58), c2: CGPoint(x: w * 0.62, y: h * 0.8), b: CGPoint(x: w * 0.58, y: h * 0.98)),
        ]
    }

    // Where a route's name label sits.
    static func labelPoint(route: Int, in size: CGSize) -> CGPoint {
        let all = routes(in: size)
        guard all.indices.contains(route) else { return summit(in: size) }
        return all[route].point(at: 0.5)
    }
}

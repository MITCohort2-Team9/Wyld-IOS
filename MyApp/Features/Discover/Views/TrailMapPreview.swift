import SwiftUI

// The trek's real route (OpenStreetMap geometry from TrekCatalog) drawn on plain map paper,
// north up, with start and end markers and a scale bar. Shared by the trail page, the
// full-screen map and the find viewer.
struct TrailMapPreview: View {
    let route: [Coordinate]

    private let paper = Color(hex: 0xEFEFEB)
    private let grid = Color(hex: 0xE2E2DC)
    private let routeDark = Color(hex: 0x2E3A31)
    private let routeGreen = Color(hex: 0x7FA36D)

    var body: some View {
        Canvas { ctx, size in
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(paper))
            // Light 1 km-ish grid for texture and scale.
            let proj = TrailMapGeometry(route: route, size: size)
            let step = max(proj.pointsPerKm, 24)
            var x: CGFloat = 0
            while x < size.width { ctx.stroke(Path { $0.move(to: CGPoint(x: x, y: 0)); $0.addLine(to: CGPoint(x: x, y: size.height)) }, with: .color(grid), lineWidth: 0.6); x += step }
            var y: CGFloat = 0
            while y < size.height { ctx.stroke(Path { $0.move(to: CGPoint(x: 0, y: y)); $0.addLine(to: CGPoint(x: size.width, y: y)) }, with: .color(grid), lineWidth: 0.6); y += step }

            guard proj.points.count > 1 else {
                // No mapped route: just the start point.
                if let p = proj.points.first { marker(ctx, p, 7) }
                return
            }
            var path = Path()
            path.addLines(proj.points)
            ctx.stroke(path, with: .color(routeGreen), style: StrokeStyle(lineWidth: 11, lineCap: .round, lineJoin: .round))
            ctx.stroke(path, with: .color(routeDark), style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
            marker(ctx, proj.points.first!, 6)
            marker(ctx, proj.points.last!, 7)

            // Scale bar, bottom-left.
            let barKm: CGFloat = proj.pointsPerKm > 160 ? 0.5 : (proj.pointsPerKm > 60 ? 1 : 2)
            let barLen = proj.pointsPerKm * barKm
            let origin = CGPoint(x: 12, y: size.height - 12)
            var bar = Path()
            bar.move(to: origin); bar.addLine(to: CGPoint(x: origin.x + barLen, y: origin.y))
            ctx.stroke(bar, with: .color(routeDark.opacity(0.7)), lineWidth: 2)
            ctx.draw(Text(barKm < 1 ? "500 m" : "\(Int(barKm)) km").font(NewspaperFont.system(size: 10)).foregroundStyle(routeDark.opacity(0.8)),
                     at: CGPoint(x: origin.x + barLen + 6, y: origin.y), anchor: .leading)
        }
        .accessibilityLabel("Trail map of the route")
    }

    private func marker(_ ctx: GraphicsContext, _ pt: CGPoint, _ r: CGFloat) {
        let rect = CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2)
        ctx.fill(Path(ellipseIn: rect), with: .color(.white))
        ctx.stroke(Path(ellipseIn: rect), with: .color(routeDark), lineWidth: 2.5)
    }
}

// Projects a route into a view: north up, equal scale on both axes, padded to fit.
// Also gives points along the route for the route label and the find pins.
struct TrailMapGeometry {
    let points: [CGPoint]
    let pointsPerKm: CGFloat
    private let lengths: [CGFloat]

    init(route: [Coordinate], size: CGSize, padding: CGFloat = 34) {
        guard let first = route.first else { points = []; pointsPerKm = 40; lengths = []; return }
        let lats = route.map(\.latitude), lons = route.map(\.longitude)
        let minLat = lats.min()!, maxLat = lats.max()!, minLon = lons.min()!, maxLon = lons.max()!
        let kx = 111.32 * cos((minLat + maxLat) / 2 * .pi / 180)   // km per degree of longitude
        let ky = 110.54                                            // km per degree of latitude
        let wKm = max((maxLon - minLon) * kx, 0.3), hKm = max((maxLat - minLat) * ky, 0.3)
        let scale = min((size.width - padding * 2) / wKm, (size.height - padding * 2) / hKm)
        let ox = (size.width - wKm * scale) / 2, oy = (size.height - hKm * scale) / 2
        let cx = (maxLon - minLon) * kx < 0.3 ? (0.3 - (maxLon - minLon) * kx) / 2 : 0
        let cy = (maxLat - minLat) * ky < 0.3 ? (0.3 - (maxLat - minLat) * ky) / 2 : 0
        points = route.map { c in
            CGPoint(x: ox + ((c.longitude - minLon) * kx + cx) * scale,
                    y: oy + ((maxLat - c.latitude) * ky + cy) * scale)
        }
        _ = first
        pointsPerKm = scale
        var acc: [CGFloat] = [0]
        for (a, b) in zip(points, points.dropFirst()) { acc.append(acc.last! + hypot(b.x - a.x, b.y - a.y)) }
        lengths = acc
    }

    // The point a fraction t (0…1) of the way along the route.
    func point(at t: CGFloat) -> CGPoint {
        guard points.count > 1, let total = lengths.last, total > 0 else { return points.first ?? .zero }
        let target = total * min(max(t, 0), 1)
        for i in 1..<points.count where lengths[i] >= target {
            let seg = lengths[i] - lengths[i - 1]
            let u = seg > 0 ? (target - lengths[i - 1]) / seg : 0
            return CGPoint(x: points[i - 1].x + (points[i].x - points[i - 1].x) * u,
                           y: points[i - 1].y + (points[i].y - points[i - 1].y) * u)
        }
        return points.last!
    }
}

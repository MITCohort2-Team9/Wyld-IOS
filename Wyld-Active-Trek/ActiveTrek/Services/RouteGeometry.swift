import Foundation
import CoreLocation

/// Measures positions against a mapped route: distance travelled along it and
/// how far off it a point is. Uses a local equirectangular projection, which is
/// accurate to well under a metre over trail-sized areas.
struct RouteGeometry: Sendable {
    let coordinates: [Coordinate]
    /// Distance along the route at each vertex (meters).
    let cumulative: [Double]
    var length: Double { cumulative.last ?? 0 }

    private let originLatitude: Double
    private let originLongitude: Double
    private let metersPerDegreeLatitude = 110_540.0
    private let metersPerDegreeLongitude: Double

    init(_ coordinates: [Coordinate]) {
        self.coordinates = coordinates
        let origin = coordinates.first ?? Coordinate(0, 0)
        originLatitude = origin.latitude
        originLongitude = origin.longitude
        metersPerDegreeLongitude = 111_320.0 * cos(origin.latitude * .pi / 180)

        var running = 0.0
        var cumulative: [Double] = []
        for (i, c) in coordinates.enumerated() {
            if i > 0 { running += c.location.distance(from: coordinates[i - 1].location) }
            cumulative.append(running)
        }
        self.cumulative = cumulative
    }

    private func planar(_ c: Coordinate) -> SIMD2<Double> {
        SIMD2((c.longitude - originLongitude) * metersPerDegreeLongitude,
              (c.latitude - originLatitude) * metersPerDegreeLatitude)
    }

    /// Nearest point on the route to `c`.
    /// - Returns: distance along the route to that point, and the perpendicular offset in meters.
    func project(_ c: Coordinate) -> (along: Double, offset: Double) {
        project(c, near: nil, within: 0)
    }

    /// Like `project(_:)`, but when several parts of the route lie within
    /// `tolerance` meters of `c` (e.g. stacked switchbacks), picks the one whose
    /// distance along the route is closest to `hint` instead of the nearest one.
    func project(_ c: Coordinate, near hint: Double?, within tolerance: Double) -> (along: Double, offset: Double) {
        guard coordinates.count > 1 else {
            return (0, coordinates.first.map { $0.location.distance(from: c.location) } ?? .infinity)
        }
        let p = planar(c)
        var nearest = (along: 0.0, offset: Double.infinity)
        var preferred: (along: Double, offset: Double)?
        for i in 0..<(coordinates.count - 1) {
            let a = planar(coordinates[i])
            let b = planar(coordinates[i + 1])
            let ab = b - a
            let lengthSquared = (ab * ab).sum()
            let t = lengthSquared > 0 ? max(0, min(1, ((p - a) * ab).sum() / lengthSquared)) : 0
            let closest = a + ab * t
            let d = p - closest
            let offset = (d * d).sum().squareRoot()
            let along = cumulative[i] + (cumulative[i + 1] - cumulative[i]) * t
            if offset < nearest.offset { nearest = (along, offset) }
            if let hint, offset <= tolerance,
               abs(along - hint) < abs((preferred?.along ?? .infinity) - hint) {
                preferred = (along, offset)
            }
        }
        return preferred ?? nearest
    }

    /// Coordinate at a given distance along the route.
    func coordinate(atDistance meters: Double) -> Coordinate {
        guard let last = coordinates.last else { return Coordinate(0, 0) }
        guard meters > 0 else { return coordinates[0] }
        for i in 1..<coordinates.count where cumulative[i] >= meters {
            let segment = cumulative[i] - cumulative[i - 1]
            let t = segment > 0 ? (meters - cumulative[i - 1]) / segment : 0
            let a = coordinates[i - 1], b = coordinates[i]
            return Coordinate(a.latitude + (b.latitude - a.latitude) * t,
                              a.longitude + (b.longitude - a.longitude) * t)
        }
        return last
    }

    /// Splits the route into the walked part and the part still ahead.
    func split(atDistance meters: Double) -> (done: [CLLocationCoordinate2D], ahead: [CLLocationCoordinate2D]) {
        guard meters > 0 else { return ([], coordinates.map(\.clCoordinate)) }
        guard meters < length else { return (coordinates.map(\.clCoordinate), []) }
        let cut = coordinate(atDistance: meters)
        let index = cumulative.firstIndex { $0 >= meters } ?? coordinates.count
        let done = coordinates[..<index].map(\.clCoordinate) + [cut.clCoordinate]
        let ahead = [cut.clCoordinate] + coordinates[index...].map(\.clCoordinate)
        return (done, ahead)
    }
}

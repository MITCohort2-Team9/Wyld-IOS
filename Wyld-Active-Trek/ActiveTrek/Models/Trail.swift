import Foundation
import CoreLocation

struct Coordinate: Codable, Hashable, Sendable {
    var latitude: Double
    var longitude: Double

    init(_ latitude: Double, _ longitude: Double) {
        self.latitude = latitude
        self.longitude = longitude
    }

    init(_ coordinate: CLLocationCoordinate2D) {
        self.latitude = coordinate.latitude
        self.longitude = coordinate.longitude
    }

    var clCoordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    var location: CLLocation { CLLocation(latitude: latitude, longitude: longitude) }
}

enum TrailDifficulty: String, Codable, Sendable {
    case easy = "Easy", moderate = "Moderate", hard = "Hard"
}

struct Trail: Identifiable, Codable, Hashable, Sendable {
    let id: String
    var name: String
    var destination: String
    var difficulty: TrailDifficulty
    var distanceKm: Double
    var durationText: String
    var summary: String
    var elevationGainMeters: Int
    var startingPoint: String
    var access: String
    var heroImageName: String?
    /// Ordered route geometry from trailhead to the end point.
    var route: [Coordinate]
    var checkpoints: [Checkpoint]
    var specialPlaces: [SpecialPlace]
    var restrictedAreas: [RestrictedArea]
    var questTemplates: [Quest]
    /// True when geometry/content is illustrative sample data rather than surveyed data.
    var isSampleData: Bool

    /// False for a GPS-only trail: just a trailhead, no mapped route. The trek is
    /// still tracked (distance, time, climb, finds) but has no route progress,
    /// checkpoints or off-route warnings.
    var isMapped: Bool { route.count > 1 }

    var trailhead: Coordinate { route.first ?? Coordinate(0, 0) }
    var endPoint: Coordinate { route.last ?? Coordinate(0, 0) }
    var metaLine: String {
        "\(difficulty.rawValue) · \(String(format: "%.1f", distanceKm)) km · \(durationText)"
    }
}

struct Checkpoint: Identifiable, Codable, Hashable, Sendable {
    /// 1-based, in walking order.
    let index: Int
    var name: String
    var coordinate: Coordinate
    var id: Int { index }
}

enum CheckpointState: Sendable {
    case locked, available, completed
}

enum SpecialPlaceKind: String, Codable, Sendable {
    case viewpoint, landmark, historic, water

    var label: String {
        switch self {
        case .viewpoint: "Viewpoint"
        case .landmark: "Landmark"
        case .historic: "Historic"
        case .water: "Water point"
        }
    }

    var systemImage: String {
        switch self {
        case .viewpoint: "eye.fill"
        case .landmark: "mountain.2.fill"
        case .historic: "building.columns.fill"
        case .water: "drop.fill"
        }
    }
}

struct SpecialPlace: Identifiable, Codable, Hashable, Sendable {
    let id: String
    var name: String
    var kind: SpecialPlaceKind
    var coordinate: Coordinate
    var summary: String
    var offTrailMeters: Int
    var imageName: String?
    var verification: String
}

struct RestrictedArea: Identifiable, Codable, Hashable, Sendable {
    let id: String
    var title: String
    var message: String
    var accessInfo: String
    var center: Coordinate
    var radiusMeters: Double
    var affectsSegment: String
}

/// Community-documented place shown in the Discoveries tab (TM/06).
struct TrailDiscovery: Identifiable, Hashable, Sendable {
    let id: String
    var title: String
    var category: String
    var subtitle: String
    var imageName: String
}

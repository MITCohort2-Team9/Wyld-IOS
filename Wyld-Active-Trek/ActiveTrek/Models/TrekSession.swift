import Foundation
import CoreLocation

enum TrekStatus: String, Codable, Sendable {
    case active, paused, completed, partial

    var isFinished: Bool { self == .completed || self == .partial }
}

struct TrackPoint: Codable, Hashable, Sendable {
    var latitude: Double
    var longitude: Double
    var altitude: Double
    var horizontalAccuracy: Double
    var verticalAccuracy: Double
    var timestamp: Date

    init(_ location: CLLocation) {
        latitude = location.coordinate.latitude
        longitude = location.coordinate.longitude
        altitude = location.altitude
        horizontalAccuracy = location.horizontalAccuracy
        verticalAccuracy = location.verticalAccuracy
        timestamp = location.timestamp
    }

    var coordinate: Coordinate { Coordinate(latitude, longitude) }
    var location: CLLocation {
        CLLocation(
            coordinate: coordinate.clCoordinate, altitude: altitude,
            horizontalAccuracy: horizontalAccuracy, verticalAccuracy: verticalAccuracy,
            timestamp: timestamp
        )
    }
}

struct Detour: Identifiable, Codable, Hashable, Sendable {
    let id: UUID
    var startedAt: Date
    var endedAt: Date?
    var activeSeconds: TimeInterval = 0
    var lastResumedAt: Date?
    var points: [TrackPoint] = []
    var distanceMeters: Double = 0
    var climbMeters: Double = 0
    var name: String = ""
    var pathType: String = ""
    var submittedAt: Date?

    var isPaused: Bool { lastResumedAt == nil && endedAt == nil }

    func elapsed(at now: Date) -> TimeInterval {
        activeSeconds + (lastResumedAt.map { now.timeIntervalSince($0) } ?? 0)
    }
}

/// One trek on one trail. Persisted after every meaningful change so a trek
/// survives app termination and can be resumed.
struct TrekSession: Identifiable, Codable, Sendable {
    let id: UUID
    let trailID: String
    var scheduledTrekID: UUID?
    var startedAt: Date
    var endedAt: Date?
    var status: TrekStatus
    /// Active time accumulated before the most recent resume.
    var accumulatedActiveSeconds: TimeInterval = 0
    /// Set while the trek is running; `nil` while paused or finished.
    var lastResumedAt: Date?
    var path: [TrackPoint] = []
    var distanceMeters: Double = 0
    var climbMeters: Double = 0
    /// Furthest distance along the mapped route reached (meters).
    var routeProgressMeters: Double = 0
    var routeLengthMeters: Double
    var reachedCheckpoints: [Int] = []
    var quests: [Quest]
    var findingIDs: [UUID] = []
    var detours: [Detour] = []
    var pausedAt: Date?

    var progressFraction: Double {
        routeLengthMeters > 0 ? min(1, routeProgressMeters / routeLengthMeters) : 0
    }

    func elapsed(at now: Date) -> TimeInterval {
        accumulatedActiveSeconds + (lastResumedAt.map { now.timeIntervalSince($0) } ?? 0)
    }
}

struct ScheduledTrek: Identifiable, Codable, Hashable, Sendable {
    let id: UUID
    var trailID: String
    var date: Date
    var crewName: String?

    func isOverdue(now: Date = .now) -> Bool {
        !Calendar.current.isDate(date, inSameDayAs: now) && date < now
    }
}

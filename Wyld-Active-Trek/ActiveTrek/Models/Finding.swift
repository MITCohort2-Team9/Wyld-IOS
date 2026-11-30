import Foundation

enum SyncState: String, Codable, Sendable {
    /// Saved on device, waiting for a connection.
    case queued
    case uploading
    /// Accepted by the server; a reviewer still has to verify it.
    case pendingReview
    case failed
}

/// A photo-backed observation captured on the trail (discovery, wildlife, quest evidence).
struct Finding: Identifiable, Codable, Hashable, Sendable {
    let id: UUID
    var trailID: String
    var sessionID: UUID?
    var questID: String?
    var checkpointIndex: Int?
    var type: String?
    var note: String
    var photoFileName: String
    var capturedAt: Date
    var coordinate: Coordinate?
    var horizontalAccuracy: Double?
    var syncState: SyncState
}

enum FindingType: String, CaseIterable, Identifiable {
    case trailJunction = "Trail junction"
    case viewpoint = "Viewpoint"
    case wildlife = "Wildlife"
    case plant = "Plant or flower"
    case historic = "Historic feature"
    case water = "Water source"
    case hazard = "Hazard"
    case other = "Other"

    var id: String { rawValue }
}

/// Map style and layer choices (TM/05, TM/09). Persisted in UserDefaults.
struct MapPreferences: Codable, Equatable {
    enum Style: String, Codable, CaseIterable, Identifiable {
        case standard, satellite, hybrid
        var id: String { rawValue }
        var title: String {
            switch self {
            case .standard: "Standard"
            case .satellite: "Satellite"
            case .hybrid: "Hybrid"
            }
        }
        var subtitle: String {
            switch self {
            case .standard: "Roads & paths"
            case .satellite: "Imagery"
            case .hybrid: "Imagery + labels"
            }
        }
    }

    var style: Style = .standard
    var realisticElevation = true
    var showCheckpoints = true
    var showSpecialPlaces = true
    var showOtherTrails = true
    var showGroupMembers = true
    var showRestrictedAreas = true
}

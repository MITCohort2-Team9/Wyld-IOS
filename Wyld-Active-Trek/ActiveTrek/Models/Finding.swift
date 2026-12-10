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

    // Nature record (see NatureLog.swift). All optional so finds saved before
    // these fields existed still load.
    /// `NatureCategory` raw value.
    var category: String? = nil
    var speciesName: String? = nil
    var scientificName: String? = nil
    /// What it was doing, or the kind of feature (e.g. "Flowering", "Spring").
    var detail: String? = nil
    var count: Int? = nil
    var confidence: IDConfidence? = nil
    /// Metres above sea level, from GPS.
    var altitude: Double? = nil
    /// What the public records say, once checked (needs a connection).
    var natureCheck: NatureCheck? = nil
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
        /// Apple Maps styles.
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
    /// Apple's 3D terrain where available.
    var realisticElevation = true
    var showContours = true
    var showCheckpoints = true
    var showSpecialPlaces = true
    var showOtherTrails = true
    var showGroupMembers = true
    var showRestrictedAreas = true

    init() {}

    /// Tolerates preferences saved before newer keys existed.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = MapPreferences()
        style = try c.decodeIfPresent(Style.self, forKey: .style) ?? d.style
        realisticElevation = try c.decodeIfPresent(Bool.self, forKey: .realisticElevation) ?? d.realisticElevation
        showContours = try c.decodeIfPresent(Bool.self, forKey: .showContours) ?? d.showContours
        showCheckpoints = try c.decodeIfPresent(Bool.self, forKey: .showCheckpoints) ?? d.showCheckpoints
        showSpecialPlaces = try c.decodeIfPresent(Bool.self, forKey: .showSpecialPlaces) ?? d.showSpecialPlaces
        showOtherTrails = try c.decodeIfPresent(Bool.self, forKey: .showOtherTrails) ?? d.showOtherTrails
        showGroupMembers = try c.decodeIfPresent(Bool.self, forKey: .showGroupMembers) ?? d.showGroupMembers
        showRestrictedAreas = try c.decodeIfPresent(Bool.self, forKey: .showRestrictedAreas) ?? d.showRestrictedAreas
    }
}

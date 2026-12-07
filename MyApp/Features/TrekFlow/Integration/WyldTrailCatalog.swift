import Foundation

// Trail content for the Active Trek module, keyed by the same ids as Discover's `Trek`s.
//
// Mapped trails (route, checkpoints, quests) come from the Active Trek module's
// `SampleTrailRepository`. Every other trek gets a GPS-only trail: a trailhead
// only, so the trek is still tracked live (distance, time, climb, finds) but has
// no route progress or checkpoints. Nothing is invented for those treks.
struct WyldTrailCatalog: TrailProviding {
    private let mapped = SampleTrailRepository()
    let allTrails: [Trail]

    init() {
        let mappedIDs = Set(mapped.allTrails.map(\.id))
        let unmapped = Self.knownTreks
            .filter { !mappedIDs.contains($0.id) }
            .compactMap(Self.gpsOnlyTrail(for:))
        allTrails = mapped.allTrails + unmapped
    }

    func trail(id: String) -> Trail? { allTrails.first { $0.id == id } }

    func discoveries(forTrail id: String) -> [TrailDiscovery] { mapped.discoveries(forTrail: id) }

    /// Every trek the app can schedule (Discover deck + My Journey extras).
    static var knownTreks: [Trek] { Trek.all + [.rajmachi, .kumbhe, .harishchandragad] }

    /// Approximate trailheads for treks without a mapped route. Only used to place
    /// the map before the first GPS fix — the trek itself is recorded from GPS.
    /// SAMPLE: replace with surveyed trailheads from the content API.
    static let trailheads: [String: Coordinate] = [
        "kaas-plateau": Coordinate(17.7203, 73.8236),
        "devkund-waterfall": Coordinate(18.4433, 73.3880),
        "kumbhe-waterfall": Coordinate(18.2880, 73.4230),
        "harishchandragad": Coordinate(19.4017, 73.7980),
    ]

    /// A GPS-only trail built from a Discover trek's own (labelled) details.
    static func gpsOnlyTrail(for trek: Trek) -> Trail? {
        guard let head = trailheads[trek.id] else { return nil }
        let km = Double(trek.distanceLabel.filter { $0.isNumber || $0 == "." }) ?? 0
        let climb = Int(trek.climbValue.filter(\.isNumber)) ?? 0
        let difficulty = TrailDifficulty(rawValue: trek.difficulty.capitalized) ?? .moderate
        return Trail(
            id: trek.id, name: trek.name, destination: trek.name, difficulty: difficulty,
            distanceKm: km, durationText: trek.durationLabel,
            summary: "No mapped route yet. Your walk is recorded from GPS: distance, time, climb and finds.",
            elevationGainMeters: climb, startingPoint: trek.meetPoint,
            access: "Check local access before you go",
            heroImageName: nil, route: [head], checkpoints: [], specialPlaces: [],
            restrictedAreas: [], questTemplates: [], isSampleData: true)
    }
}

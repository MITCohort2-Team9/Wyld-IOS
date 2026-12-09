import Foundation

// Trail content for the Active Trek module, keyed by the same ids as Discover's `Trek`s.
//
// Every trek's trail comes from `SampleTrailRepository`, which builds it from `TrekCatalog`
// (the one source of trek facts): OpenStreetMap route, checkpoints and special places.
// A trek without a mapped route (Kaas Plateau) gets a GPS-only trail: a start point only,
// so the walk is still tracked (distance, time, climb, finds) without route progress.
struct WyldTrailCatalog: TrailProviding {
    private let repository = SampleTrailRepository()
    var allTrails: [Trail] { repository.allTrails }

    func trail(id: String) -> Trail? { repository.trail(id: id) }

    func discoveries(forTrail id: String) -> [TrailDiscovery] { repository.discoveries(forTrail: id) }
}

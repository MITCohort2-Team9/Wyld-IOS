import Foundation
import CoreLocation
import Observation

/// Looks finds up in GBIF, the open global database of biodiversity records that
/// researchers publish to (museums, surveys, eBird, iNaturalist…). No key needed.
/// Only a species name and a coordinate are sent.
enum GBIF {
    private static let base = URL(string: "https://api.gbif.org/v1")!
    /// GBIF Backbone Taxonomy, used to look species up by their common name.
    private static let backbone = "d7dddbf4-2cf0-4f39-9b2a-bb099caae36c"

    enum Kingdom: Int {
        case animals = 1, fungi = 5, plants = 6
        var name: String {
            switch self {
            case .animals: "Animalia"
            case .fungi: "Fungi"
            case .plants: "Plantae"
            }
        }
        init(_ category: NatureCategory) {
            switch category.group {
            case .animals: self = .animals
            case .plants: self = category == .fungus ? .fungi : .plants
            case .earth: self = .plants
            }
        }
    }

    /// Records of `scientificName` within `radiusKm` of `coordinate`, the latest year,
    /// and the species' IUCN Red List category.
    static func check(scientificName: String, kingdom: Kingdom, at coordinate: CLLocationCoordinate2D,
                      radiusKm: Int = NatureCheck.radiusKm) async throws -> NatureCheck {
        let match: Match = try await get("species/match", [
            "name": scientificName, "kingdom": kingdom.name, "strict": "true",
        ])
        var query = [
            "geoDistance": String(format: "%.4f,%.4f,%dkm", coordinate.latitude, coordinate.longitude, radiusKm),
            "limit": "0", "facet": "year", "facetLimit": "300",
            "kingdomKey": String(kingdom.rawValue),
        ]
        // Species: by name, so a synonym isn't merged into a broader (e.g. domestic) species.
        // Genus and above: by key, which includes every species in it.
        if let key = match.usageKey, (match.rank ?? "") != "SPECIES", (match.rank ?? "") != "SUBSPECIES" {
            query["taxonKey"] = String(key)
        } else {
            query["scientificName"] = scientificName
        }
        let records: OccurrenceSearch = try await get("occurrence/search", query)
        let years = records.facets?.flatMap(\.counts).compactMap { Int($0.name) } ?? []

        var iucn: String?
        if let key = match.usageKey {
            iucn = (try? await get("species/\(key)/iucnRedListCategory", [:]) as RedList)?.code
        }
        return NatureCheck(taxonKey: match.usageKey, scientificName: scientificName,
                           recordsNearby: records.count, lastRecordedYear: years.max(),
                           iucnCode: iucn, checkedAt: .now)
    }

    /// Records of each kind of life within `radiusKm` of a place.
    static func lifeNearby(_ coordinate: CLLocationCoordinate2D, radiusKm: Int = 10) async throws -> LifeNearby {
        let result: OccurrenceSearch = try await get("occurrence/search", [
            "geoDistance": String(format: "%.4f,%.4f,%dkm", coordinate.latitude, coordinate.longitude, radiusKm),
            "limit": "0", "facet": ["classKey", "kingdomKey"], "facetLimit": "60",
        ])
        var byClass: [Int: Int] = [:], byKingdom: [Int: Int] = [:]
        for facet in result.facets ?? [] {
            for c in facet.counts {
                guard let key = Int(c.name) else { continue }
                if facet.field == "CLASS_KEY" { byClass[key] = c.count } else { byKingdom[key] = c.count }
            }
        }
        return LifeNearby(total: result.count, radiusKm: radiusKm, byClass: byClass, byKingdom: byKingdom)
    }

    /// Species whose common name matches, from the whole GBIF backbone.
    static func searchSpecies(_ text: String, category: NatureCategory) async throws -> [SpeciesInfo] {
        let kingdom = Kingdom(category)
        let result: SpeciesSearch = try await get("species/search", [
            "q": text, "qField": "VERNACULAR", "rank": "SPECIES", "datasetKey": backbone,
            "highertaxonKey": String(kingdom.rawValue), "limit": "15",
        ])
        var list: [SpeciesInfo] = []
        for r in result.results {
            guard let scientific = r.canonicalName, !list.contains(where: { $0.scientificName == scientific }) else { continue }
            let english = r.vernacularNames?.first { ["eng", "en", ""].contains($0.language ?? "") }?.vernacularName
            let common: String = english.map { $0.prefix(1).uppercased() + $0.dropFirst() } ?? scientific
            list.append(SpeciesInfo(commonName: common, scientificName: scientific, category: category))
        }
        return list
    }

    // MARK: Networking

    private static func get<T: Decodable>(_ path: String, _ query: [String: Any]) async throws -> T {
        var components = URLComponents(url: base.appending(path: path), resolvingAgainstBaseURL: false)!
        components.queryItems = query.flatMap { key, value -> [URLQueryItem] in
            if let values = value as? [String] { return values.map { URLQueryItem(name: key, value: $0) } }
            return [URLQueryItem(name: key, value: "\(value)")]
        }
        var request = URLRequest(url: components.url!)
        request.timeoutInterval = 20
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return try JSONDecoder().decode(T.self, from: data)
    }

    private struct Match: Decodable { let usageKey: Int?; let rank: String? }
    private struct RedList: Decodable { let code: String? }
    private struct OccurrenceSearch: Decodable {
        struct Facet: Decodable {
            struct Count: Decodable { let name: String; let count: Int }
            let field: String
            let counts: [Count]
        }
        let count: Int
        let facets: [Facet]?
    }
    private struct SpeciesSearch: Decodable {
        struct Result: Decodable {
            struct Vernacular: Decodable { let vernacularName: String; let language: String? }
            let canonicalName: String?
            let vernacularNames: [Vernacular]?
        }
        let results: [Result]
    }
}

/// How much life has been recorded around a place, by kind.
struct LifeNearby: Hashable, Sendable {
    let total: Int
    let radiusKm: Int
    let byClass: [Int: Int]
    let byKingdom: [Int: Int]

    struct Row: Hashable, Identifiable {
        let title: String
        let systemImage: String
        let count: Int
        var id: String { title }
    }

    /// Main groups, most recorded first; empty groups left out.
    var rows: [Row] {
        let reptiles = [358, 11592253, 11418114].reduce(0) { $0 + (byClass[$1] ?? 0) }
        return [
            Row(title: "Birds", systemImage: "bird.fill", count: byClass[212] ?? 0),
            Row(title: "Plants", systemImage: "leaf.fill", count: byKingdom[6] ?? 0),
            Row(title: "Insects", systemImage: "ladybug.fill", count: byClass[216] ?? 0),
            Row(title: "Frogs & toads", systemImage: "drop.fill", count: byClass[131] ?? 0),
            Row(title: "Reptiles", systemImage: "lizard.fill", count: reptiles),
            Row(title: "Mammals", systemImage: "pawprint.fill", count: byClass[359] ?? 0),
            Row(title: "Spiders", systemImage: "ant.fill", count: byClass[367] ?? 0),
            Row(title: "Fungi", systemImage: "leaf.circle.fill", count: byKingdom[5] ?? 0),
        ]
        .filter { $0.count > 0 }
        .sorted { $0.count > $1.count }
    }
}

/// Runs records checks for logged finds (when online) and caches lookups for
/// places and community finds shown in Discover.
@Observable
final class NatureRecords {
    @ObservationIgnored private let store: TrekStore
    @ObservationIgnored private let connectivity: ConnectivityMonitor
    @ObservationIgnored private var running = false
    /// Checks for names at places (community finds), keyed "name@lat,lon".
    private(set) var cache: [String: NatureCheck] = [:]
    @ObservationIgnored private var inFlight: Set<String> = []
    private(set) var lifeCache: [String: LifeNearby] = [:]

    init(store: TrekStore, connectivity: ConnectivityMonitor) {
        self.store = store
        self.connectivity = connectivity
        Task { await checkPending() }
    }

    /// Checks every logged find that has a name and a place but no result yet.
    @MainActor
    func checkPending() async {
        guard connectivity.isOnline, !running else { return }
        running = true
        defer { running = false }
        for finding in store.findings where finding.needsNatureCheck {
            guard let name = finding.scientificName, let coordinate = finding.coordinate,
                  let category = finding.natureCategory else { continue }
            if let check = try? await GBIF.check(scientificName: name, kingdom: .init(category), at: coordinate.clCoordinate) {
                store.updateFinding(id: finding.id) { $0.natureCheck = check }
            }
        }
    }

    /// The records check for a species at a place (Discover's community finds).
    func check(for species: SpeciesInfo, at coordinate: CLLocationCoordinate2D) -> NatureCheck? {
        cache[Self.key(species.scientificName, coordinate)]
    }

    @MainActor
    func load(_ species: SpeciesInfo, at coordinate: CLLocationCoordinate2D) async {
        let key = Self.key(species.scientificName, coordinate)
        guard cache[key] == nil, !inFlight.contains(key), connectivity.isOnline else { return }
        inFlight.insert(key)
        defer { inFlight.remove(key) }
        if let check = try? await GBIF.check(scientificName: species.scientificName, kingdom: .init(species.category), at: coordinate) {
            cache[key] = check
        }
    }

    func lifeNearby(_ coordinate: CLLocationCoordinate2D) -> LifeNearby? { lifeCache[Self.key("life", coordinate)] }

    @MainActor
    func loadLife(_ coordinate: CLLocationCoordinate2D) async throws {
        let key = Self.key("life", coordinate)
        guard lifeCache[key] == nil else { return }
        lifeCache[key] = try await GBIF.lifeNearby(coordinate)
    }

    private static func key(_ name: String, _ c: CLLocationCoordinate2D) -> String {
        String(format: "%@@%.3f,%.3f", name, c.latitude, c.longitude)
    }
}

import SwiftUI
import CoreLocation

// A trekking / nature spot around Pune shown on "Your World, Discovered".
// SAMPLE: approximate coordinates for the first release (Maharashtra, Pune region);
// replace with the content API once places come from the backend.
struct WorldPlace: Identifiable, Hashable {
    enum Kind: String { case fort, waterfall, plateau, forest, lake, peak }

    let id: String
    let name: String
    let kind: Kind
    let latitude: Double
    let longitude: Double

    var coordinate: CLLocationCoordinate2D { .init(latitude: latitude, longitude: longitude) }

    var symbol: String {
        switch kind {
        case .fort: "flag.fill"
        case .waterfall: "drop.fill"
        case .plateau: "camera.macro"
        case .forest: "tree.fill"
        case .lake: "water.waves"
        case .peak: "mountain.2.fill"
        }
    }

    // Ids match `CompletedTrek.id`, so a completed trek marks its place as discovered.
    static let pune: [WorldPlace] = [
        WorldPlace(id: "visapur-fort", name: "Visapur Fort", kind: .fort, latitude: 18.7208, longitude: 73.4878),
        WorldPlace(id: "lohagad-fort", name: "Lohagad Fort", kind: .fort, latitude: 18.7097, longitude: 73.4769),
        WorldPlace(id: "rajmachi-fort", name: "Rajmachi", kind: .fort, latitude: 18.8269, longitude: 73.3958),
        WorldPlace(id: "devkund-waterfall", name: "Devkund Waterfall", kind: .waterfall, latitude: 18.4433, longitude: 73.3880),
        WorldPlace(id: "plus-valley", name: "Plus Valley", kind: .waterfall, latitude: 18.4560, longitude: 73.4260),
        WorldPlace(id: "andharban", name: "Andharban", kind: .forest, latitude: 18.4700, longitude: 73.4010),
        WorldPlace(id: "kumbhe-waterfall", name: "Kumbhe Waterfall", kind: .waterfall, latitude: 18.2880, longitude: 73.4230),
        WorldPlace(id: "kataldhar-waterfall", name: "Kataldhar Waterfall", kind: .waterfall, latitude: 18.7790, longitude: 73.3770),
        WorldPlace(id: "sinhagad-fort", name: "Sinhagad Fort", kind: .fort, latitude: 18.3664, longitude: 73.7556),
        WorldPlace(id: "torna-fort", name: "Torna Fort", kind: .fort, latitude: 18.2770, longitude: 73.6230),
        WorldPlace(id: "tikona-fort", name: "Tikona Fort", kind: .fort, latitude: 18.6326, longitude: 73.5130),
        WorldPlace(id: "pawna-lake", name: "Pawna Lake", kind: .lake, latitude: 18.6747, longitude: 73.4880),
        WorldPlace(id: "mulshi-dam", name: "Mulshi Lake", kind: .lake, latitude: 18.5260, longitude: 73.4140),
        WorldPlace(id: "bhimashankar", name: "Bhimashankar", kind: .forest, latitude: 19.0717, longitude: 73.5358),
        WorldPlace(id: "harishchandragad", name: "Harishchandragad", kind: .peak, latitude: 19.4017, longitude: 73.7980),
        WorldPlace(id: "kaas-plateau", name: "Kaas Plateau", kind: .plateau, latitude: 17.7203, longitude: 73.8236),
    ]
}

// What the person has explored, worked out from their completed treks.
struct ExplorationSummary {
    let completed: [CompletedTrek]
    let places: [WorldPlace]

    init(completed: [CompletedTrek], places: [WorldPlace] = WorldPlace.pune) {
        self.completed = completed.filter { !$0.isPartial }
        self.places = places
    }

    var discoveredIDs: Set<String> { Set(completed.map(\.id)) }
    var discovered: [WorldPlace] { places.filter { discoveredIDs.contains($0.id) } }
    var placesDiscovered: Int { discovered.count }

    // Share of the region's places found so far (0…1).
    var progress: Double { places.isEmpty ? 0 : Double(placesDiscovered) / Double(places.count) }
    var progressPercent: Int { Int((progress * 100).rounded()) }

    var adventures: Int { completed.count }

    // Sum of the recorded distances ("6.2 km" → 6.2).
    var distanceKm: Double {
        var total = 0.0
        for trek in completed {
            let digits = trek.distance.filter { $0.isNumber || $0 == "." }
            total += Double(digits) ?? 0
        }
        return total
    }

    var distanceLabel: String {
        distanceKm >= 10 ? "\(Int(distanceKm.rounded())) km" : String(format: "%.1f km", distanceKm)
    }

    // Explorer level: one level per two completed adventures.
    var level: Int { 1 + adventures / 2 }
    var levelTitle: String {
        switch adventures {
        case 0..<2: "Wanderer"
        case 2..<6: "Explorer"
        case 6..<12: "Trailblazer"
        default: "Pathfinder"
        }
    }

    var achievements: [Achievement] { Achievement.all(for: self) }

    var waterfallsVisited: Int {
        discovered.filter { $0.kind == .waterfall }.count
    }
    var fortsVisited: Int { discovered.filter { $0.kind == .fort }.count }
    var findsLogged: Int { completed.reduce(0) { $0 + $1.finds.count } }
}

// A badge on the Profile. Earned ones are bright, locked ones muted with a lock.
struct Achievement: Identifiable, Hashable {
    let id: String
    let title: String
    let detail: String
    let symbol: String
    // Badge colours (top → bottom of the disc).
    let colors: [Color]
    let isEarned: Bool
    // "2 / 3" style progress for locked badges.
    let progress: String?

    static func all(for s: ExplorationSummary) -> [Achievement] {
        let half = (s.places.count + 1) / 2
        let km = Int(s.distanceKm)
        return [
            Achievement(id: "first-trek", title: "First Trek", detail: "Complete your first adventure.",
                        symbol: "mountain.2.fill", colors: [Color(hex: 0xE9C98A), Color(hex: 0x6E8B4E)],
                        isEarned: s.adventures >= 1, progress: s.adventures >= 1 ? nil : "0 / 1"),
            Achievement(id: "waterfall-hunter", title: "Waterfall Hunter", detail: "Visit a waterfall trail.",
                        symbol: "drop.fill", colors: [Color(hex: 0x9CC9D6), Color(hex: 0x3F6B57)],
                        isEarned: s.waterfallsVisited >= 1, progress: s.waterfallsVisited >= 1 ? nil : "0 / 1"),
            Achievement(id: "nature-explorer", title: "Nature Explorer", detail: "Log 6 finds on your treks.",
                        symbol: "tree.fill", colors: [Color(hex: 0xB7D08E), Color(hex: 0x3F5A2A)],
                        isEarned: s.findsLogged >= 6, progress: s.findsLogged >= 6 ? nil : "\(s.findsLogged) / 6"),
            Achievement(id: "trail-seeker", title: "Trail Seeker", detail: "Walk 25 km in total.",
                        symbol: "safari.fill", colors: [Color(hex: 0xF0B77A), Color(hex: 0x8C3A2E)],
                        isEarned: s.distanceKm >= 25, progress: s.distanceKm >= 25 ? nil : "\(km) / 25 km"),
            Achievement(id: "fort-keeper", title: "Fort Keeper", detail: "Climb 3 different forts.",
                        symbol: "flag.fill", colors: [Color(hex: 0xD9BC7E), Color(hex: 0x7A2E2E)],
                        isEarned: s.fortsVisited >= 3, progress: s.fortsVisited >= 3 ? nil : "\(s.fortsVisited) / 3"),
            Achievement(id: "sahyadri-regular", title: "Sahyadri Regular", detail: "Complete 10 adventures.",
                        symbol: "figure.hiking", colors: [Color(hex: 0xC7B3E0), Color(hex: 0x4A3F6B)],
                        isEarned: s.adventures >= 10, progress: s.adventures >= 10 ? nil : "\(s.adventures) / 10"),
            Achievement(id: "half-the-map", title: "Half the Map", detail: "Discover half the places around Pune.",
                        symbol: "map.fill", colors: [Color(hex: 0xA9D4C2), Color(hex: 0x2F5E58)],
                        isEarned: s.progress >= 0.5, progress: s.progress >= 0.5 ? nil : "\(s.placesDiscovered) / \(half)"),
        ]
    }
}

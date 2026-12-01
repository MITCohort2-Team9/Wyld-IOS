import Foundation

struct Trek: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let location: String
    let tag: String
    let photo: DiscoverPhoto
    let distanceKm: Double
    let durationLabel: String
    let elevationGainM: Int
    let difficulty: String
    let rating: Double

    var distanceLabel: String {
        distanceKm.truncatingRemainder(dividingBy: 1) == 0
            ? "\(Int(distanceKm)) km"
            : "\(distanceKm) km"
    }

    var elevationLabel: String { "+\(elevationGainM) m" }
    var ratingLabel: String { String(format: "%.1f ★", rating) }
}

extension Trek {
    static let all: [Trek] = [
        Trek(
            name: "Visapur Fort",
            location: "Malavli, Pune · 52 km away",
            tag: "Fort · best in monsoon",
            photo: .visapurFort,
            distanceKm: 5.5,
            durationLabel: "~3 h",
            elevationGainM: 150,
            difficulty: "Easy",
            rating: 4.6
        ),
        Trek(
            name: "Kaas Plateau",
            location: "Satara · 125 km away",
            tag: "Wildflowers · bloom Sep-Oct",
            photo: .kaasPlateau,
            distanceKm: 4,
            durationLabel: "~2 h",
            elevationGainM: 80,
            difficulty: "Easy",
            rating: 4.7
        ),
        Trek(
            name: "Plus Valley",
            location: "Sahyadri Range · 80 km away",
            tag: "Valley · monsoon falls",
            photo: .plusValley,
            distanceKm: 8,
            durationLabel: "~5 h",
            elevationGainM: 350,
            difficulty: "Moderate",
            rating: 4.4
        ),
        Trek(
            name: "Devkund Waterfall",
            location: "Bhira, Raigad · 87 km away",
            tag: "Waterfall · plunge pool",
            photo: .devkundWaterfall,
            distanceKm: 9,
            durationLabel: "~4 h",
            elevationGainM: 120,
            difficulty: "Easy",
            rating: 4.5
        ),
    ]
}

import SwiftUI

/// A community report shown under "What to expect now".
struct CommunityFind: Hashable {
    enum Kind: Hashable { case bird, flower, frog, butterfly, plant }
    let kind: Kind
    let name: String
    let quote: String
    let when: String

    var symbol: String {
        switch kind {
        case .bird: return "bird.fill"
        case .flower: return "camera.macro"
        case .frog: return "tortoise.fill"
        case .butterfly: return "ladybug.fill"
        case .plant: return "leaf.fill"
        }
    }
}

/// One entry in the optional "Know before you go" dropdown.
struct SafetyNote: Hashable {
    let title: String
    let detail: String
}

/// One day in the 5-day strip. Sample forecast until a weather service is wired in.
struct ForecastDay: Hashable {
    let day: String
    let icon: WYLDIcon
    let temp: Int
    let label: String
}

/// Boarding-pass identity for a destination (ink + paper colours, airport-style code).
struct PassStyle: Hashable {
    let code: String
    let genre: String
    let ink: UInt32
    let paper: UInt32
}

struct Trek: Identifiable, Hashable {
    /// Stable slug, also used as the zoom-transition source id.
    let id: String
    let name: String
    let location: String
    let tag: String
    let photo: DiscoverPhoto
    let distanceLabel: String
    let durationLabel: String
    let climbValue: String
    let climbLabel: String
    let difficulty: String
    let rating: Double
    let routes: [String]
    let finds: [CommunityFind]
    let safetyNotes: [SafetyNote]
    let meetPoint: String
    let startTip: String
    let pass: PassStyle

    var ratingLabel: String { String(format: "%.1f ★", rating) }

    /// Asset name for the i-th "What to expect now" photo, e.g. "Finds/find-plus-valley-2".
    func findImageName(_ i: Int) -> String { "Finds/find-\(id)-\(i + 1)" }
}

extension Trek {
    /// Shared sample forecast (Figma: "Sample forecast").
    static let sampleForecast: [ForecastDay] = [
        ForecastDay(day: "Sat", icon: .weatherCloudRain, temp: 26, label: "Showers"),
        ForecastDay(day: "Sun", icon: .weatherCloud, temp: 27, label: "Cloudy"),
        ForecastDay(day: "Mon", icon: .weatherSun, temp: 28, label: "Clear"),
        ForecastDay(day: "Tue", icon: .weatherCloud, temp: 27, label: "Cloudy"),
        ForecastDay(day: "Wed", icon: .weatherCloudRain, temp: 25, label: "Showers"),
    ]

    /// Content copied from the Figma Discover deck (DW/01–01d) and trail pages (DW/03–03d).
    /// Stats, finds and safety notes are SAMPLE data, as labelled in the design.
    static let all: [Trek] = [
        Trek(
            id: "visapur-fort",
            name: "Visapur Fort",
            location: "Malavli, Pune · 52 km away",
            tag: "Fort · best in monsoon",
            photo: .visapurFort,
            distanceLabel: "5.5 km", durationLabel: "~3 h",
            climbValue: "+150 m", climbLabel: "Climb",
            difficulty: "Easy", rating: 4.6,
            routes: ["Main", "Long", "Sunrise"],
            finds: [
                CommunityFind(kind: .flower, name: "Karvi in bloom", quote: "“Karvi near the second gate. Purple all the way up — go before 9.”", when: "Seen 2 days ago"),
                CommunityFind(kind: .bird, name: "Whistling thrush", quote: "“Heard by the stream, views across to Lohagad.”", when: "Heard 6 days ago"),
                CommunityFind(kind: .butterfly, name: "Blue Mormon", quote: "“Three of them near the caves.”", when: "Seen 5 days ago"),
            ],
            safetyNotes: [
                SafetyNote(title: "Rock-cut steps near the gate", detail: "Steep and wet in parts · sample alert"),
                SafetyNote(title: "Forest entry closes 5 pm", detail: "Plan to be down before dusk · sample alert"),
            ],
            meetPoint: "Malavli station",
            startTip: "Start early: the steps get busy after 9 (sample tip).",
            pass: PassStyle(code: "VSP", genre: "FORT · MONSOON", ink: 0x8A4B2A, paper: 0xF4E9D8)
        ),
        Trek(
            id: "kaas-plateau",
            name: "Kaas Plateau",
            location: "Satara · 125 km away",
            tag: "Wildflowers · bloom Sep–Oct",
            photo: .kaasPlateau,
            distanceLabel: "4 km", durationLabel: "~2 h",
            climbValue: "+60 m", climbLabel: "Climb",
            difficulty: "Easy", rating: 4.7,
            routes: ["Main loop", "Lake trail", "Flower walk"],
            finds: [
                CommunityFind(kind: .flower, name: "Bladderwort carpet", quote: "“Purple everywhere past the first gate.”", when: "Seen yesterday"),
                CommunityFind(kind: .flower, name: "Smithia flowers", quote: "“Yellow patches near Kumudini lake.”", when: "Seen 3 days ago"),
                CommunityFind(kind: .bird, name: "Indian Pond Heron", quote: "“At the lake edge early morning.”", when: "Seen last week"),
            ],
            safetyNotes: [
                SafetyNote(title: "Entry by time slot in bloom season", detail: "Book ahead · sample alert"),
                SafetyNote(title: "Stay on marked paths", detail: "Flowers are protected · sample alert"),
            ],
            meetPoint: "Kaas plateau gate",
            startTip: "Start early: cooler and quieter (sample tip).",
            pass: PassStyle(code: "KAS", genre: "PLATEAU · BLOOM", ink: 0x6B3A7E, paper: 0xF0E6F1)
        ),
        Trek(
            id: "plus-valley",
            name: "Plus Valley",
            location: "Tamhini, Pune · 60 km away",
            tag: "Valley · monsoon falls",
            photo: .plusValley,
            distanceLabel: "8 km", durationLabel: "~5 h",
            climbValue: "+350 m", climbLabel: "Climb back",
            difficulty: "Moderate", rating: 4.5,
            routes: ["Main descent", "Waterfall loop", "Rim walk"],
            finds: [
                CommunityFind(kind: .bird, name: "Malabar whistling thrush", quote: "“Loud by the second stream crossing.”", when: "Heard 2 days ago"),
                CommunityFind(kind: .frog, name: "Bicoloured frog", quote: "“On the rocks near the pools.”", when: "Seen 4 days ago"),
                CommunityFind(kind: .flower, name: "Ground orchids", quote: "“Along the descent, left side.”", when: "Seen last week"),
            ],
            safetyNotes: [
                SafetyNote(title: "Slippery descent in heavy rain", detail: "Go with someone who knows the way · sample alert"),
                SafetyNote(title: "Closed on red-alert days", detail: "Check before you leave · sample alert"),
            ],
            meetPoint: "Tamhini ghat parking",
            startTip: "Start early: cooler and quieter (sample tip).",
            pass: PassStyle(code: "PLV", genre: "VALLEY · RAINFOREST", ink: 0x2F5A3A, paper: 0xE3ECDD)
        ),
        Trek(
            id: "devkund-waterfall",
            name: "Devkund Waterfall",
            location: "Bhira, Raigad · 85 km away",
            tag: "Waterfall · plunge pool",
            photo: .devkundWaterfall,
            distanceLabel: "9 km", durationLabel: "~4 h",
            climbValue: "+120 m", climbLabel: "Climb",
            difficulty: "Easy", rating: 4.6,
            routes: ["Bhira dam trail", "River trail"],
            finds: [
                CommunityFind(kind: .butterfly, name: "Crimson Rose butterfly", quote: "“Near the last river crossing.”", when: "Seen 3 days ago"),
                CommunityFind(kind: .bird, name: "Indian Pitta", quote: "“Calling in the forest stretch.”", when: "Heard last week"),
                CommunityFind(kind: .plant, name: "Wild ginger", quote: "“Flowering along the trail.”", when: "Seen last week"),
            ],
            safetyNotes: [
                SafetyNote(title: "Water can rise fast after heavy rain", detail: "Turn back if streams are high · sample alert"),
                SafetyNote(title: "Swimming in the pool is not allowed", detail: "Check local rules · sample alert"),
            ],
            meetPoint: "Bhira village",
            startTip: "Start early: cooler and quieter (sample tip).",
            pass: PassStyle(code: "DVK", genre: "WATERFALL · MONSOON", ink: 0x1F5A8C, paper: 0xE0ECF6)
        ),
    ]
}

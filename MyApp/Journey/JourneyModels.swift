import SwiftUI

/// My Journey segments (Figma MJ/01–03).
enum JourneySegment: String, CaseIterable, Hashable {
    case scheduled = "Scheduled", saved = "Saved", completed = "Completed"
}

/// Screens pushed on the My Journey NavigationStack. Each appears at most once in the path.
enum JourneyRoute: Hashable {
    case passDetail(UUID)
    case directions(UUID)
    case atlas
    case stamps
}

// MARK: - Saved

struct SavedTrek: Identifiable, Hashable {
    var id: String { trek.id }
    let trek: Trek
    let savedOn: Date
    var image: String? = nil

    var caption: String { "Saved \(savedOn.formatted(.dateTime.day().month(.abbreviated))) · pick a day to schedule" }
}

// MARK: - Completed

enum Rarity: String, Hashable {
    case common = "Common", uncommon = "Uncommon", rare = "Rare", epic = "Epic", legendary = "Legendary"

    var color: Color {
        switch self {
        case .common: Color(hex: 0xF3EEDF)
        case .uncommon: Color(hex: 0x58D69B)
        case .rare: Color(hex: 0x6EA8FF)
        case .epic: Color(hex: 0xC27BFF)
        case .legendary: Color(hex: 0xFFCF5A)
        }
    }

    /// Opacity of the tight (r20) and wide (r60) glow layers.
    var glow: (inner: Double, outer: Double) {
        switch self {
        case .common: (0.35, 0.15)
        case .uncommon: (0.55, 0.30)
        case .rare: (0.65, 0.38)
        case .epic: (0.70, 0.42)
        case .legendary: (0.80, 0.50)
        }
    }
}

/// A finished trek, shown as a tall ticket. All numbers are SAMPLE data from the Figma file.
struct CompletedTrek: Identifiable, Hashable {
    let id: String
    let name: String
    let shortName: String
    let ticketImage: String
    var backImage: String? = nil
    let rarity: Rarity
    let date: String
    let distance: String
    let duration: String
    /// nil when the climb wasn't recorded.
    let climb: String?
    let climbFloors: Int
    let highestPoint: String
    let questsDone: Int
    let questsTotal: Int
    let quests: [String]
    let nextQuest: String
    /// Discover trek whose `Finds/` photos are used for the Wrapped polaroids.
    let findsTrekID: String
    let finds: [String]
    let rarestFind: String
    let steps: String
    /// Ended as partial (A/10): no Adventure Card art and no wrap.
    var isPartial = false

    var findImages: [String] { (1...3).map { "Finds/find-\(findsTrekID)-\($0)" } }
    var summary: String {
        [distance, climb, "\(finds.count) finds", "\(questsDone)/\(questsTotal) quests"].compactMap { $0 }.joined(separator: " · ")
    }
}

// MARK: - Sample data (label, don't ship as real)

private func sampleDate(_ day: Int, _ month: Int) -> Date {
    Calendar.current.date(from: DateComponents(year: 2026, month: month, day: day)) ?? .now
}

extension Trek {
    /// Treks that appear in My Journey but aren't in the Discover deck. Photos reuse the closest Discover set.
    static let rajmachi = Trek(
        id: "rajmachi-fort", name: "Rajmachi Fort", location: "Lonavala, Pune · 65 km away",
        tag: "Fort · twin forts", photo: .visapurFort,
        distanceLabel: "7.5 km", durationLabel: "~4 h", climbValue: "+300 m", climbLabel: "Climb",
        difficulty: "Moderate", rating: 4.6, routes: ["Lonavala trail", "Kondivade climb"],
        finds: Trek.all[0].finds, safetyNotes: Trek.all[0].safetyNotes,
        meetPoint: "Lonavala station", startTip: "Start early: cooler and quieter (sample tip).",
        pass: PassStyle(code: "RJM", genre: "FORT · MONSOON", ink: 0x2C3E8C, paper: 0xE6E8F4)
    )
    static let kumbhe = Trek(
        id: "kumbhe-waterfall", name: "Kumbhe Waterfall", location: "Mangaon, Raigad · 95 km away",
        tag: "Waterfall · monsoon", photo: .devkundWaterfall,
        distanceLabel: "3 km", durationLabel: "~2 h", climbValue: "+80 m", climbLabel: "Climb",
        difficulty: "Easy", rating: 4.4, routes: ["Main trail", "Viewpoint loop"],
        finds: Trek.all[3].finds, safetyNotes: Trek.all[3].safetyNotes,
        meetPoint: "Kumbhe village", startTip: "Start early: cooler and quieter (sample tip).",
        pass: PassStyle(code: "KMB", genre: "WATERFALL · MONSOON", ink: 0x1F5A8C, paper: 0xE0ECF6)
    )
    static let harishchandragad = Trek(
        id: "harishchandragad", name: "Harishchandragad", location: "Ahmednagar · 160 km away",
        tag: "Fort · Konkan Kada", photo: .visapurFort,
        distanceLabel: "10 km", durationLabel: "~6 h", climbValue: "+750 m", climbLabel: "Climb",
        difficulty: "Hard", rating: 4.8, routes: ["Pachnai route", "Khireshwar route"],
        finds: Trek.all[0].finds, safetyNotes: Trek.all[0].safetyNotes,
        meetPoint: "Pachnai village", startTip: "Start early: the climb is long (sample tip).",
        pass: PassStyle(code: "HCG", genre: "FORT · CLIFF", ink: 0x6B3A2A, paper: 0xF2E6DA)
    )
}

extension TrekPlan {
    /// Oldest first; the last is the front card.
    static let samples: [TrekPlan] = [
        TrekPlan(trek: .rajmachi, route: "Lonavala trail", date: sampleDate(6, 12), startTime: "5:30 AM",
                      meetPoint: "Lonavala station", crewLabel: "You + 2", serial: 34,
                      stackImage: "Journey/pass-stack-rajmachi-fort", detailImage: "Journey/pass-scheduled-rajmachi-fort",
                      crewDetail: "You, Aarav, Neha · all accepted"),
        TrekPlan(trek: Trek.all[0], route: "Main", date: sampleDate(22, 11), startTime: "6:30 AM",
                      meetPoint: "Malavli station", crewLabel: "You + 3", serial: 33,
                      stackImage: "Journey/pass-stack-visapur-fort", detailImage: "Journey/pass-scheduled-visapur-fort",
                      crewDetail: "You, Aarav, Neha, Rohan · all accepted"),
    ]
}

extension SavedTrek {
    static let samples: [SavedTrek] = [
        SavedTrek(trek: .harishchandragad, savedOn: sampleDate(12, 10), image: "Journey/pass-saved-harishchandragad"),
        SavedTrek(trek: .kumbhe, savedOn: sampleDate(28, 10), image: "Journey/pass-saved-kumbhe-waterfall"),
        SavedTrek(trek: Trek.all[2], savedOn: sampleDate(2, 11), image: "Journey/pass-saved-plus-valley"),
    ]
}

extension CompletedTrek {
    /// Oldest first (top of the stack); Visapur is the newest, at the front.
    static let samples: [CompletedTrek] = [
        CompletedTrek(id: "lohagad-fort", name: "Lohagad Fort", shortName: "Lohagad", ticketImage: "Journey/ticket-front-lohagad-fort",
                      rarity: .common, date: "14 Aug 2026", distance: "6.2 km", duration: "3 h 40 m", climb: "+310 m",
                      climbFloors: 103, highestPoint: "Vinchu Kata, 1,033 m", questsDone: 2, questsTotal: 3,
                      quests: ["Reach Ganesh Darwaza", "Walk Vinchu Kata", "Spot a whistling thrush"],
                      nextQuest: "spot a whistling thrush", findsTrekID: "visapur-fort",
                      finds: ["Karvi in bloom", "Whistling thrush", "Blue Mormon"], rarestFind: "Blue Mormon", steps: "8,100"),
        CompletedTrek(id: "kaas-plateau", name: "Kaas Plateau", shortName: "Kaas", ticketImage: "Journey/ticket-front-kaas-plateau",
                      rarity: .common, date: "21 Sep 2026", distance: "4.0 km", duration: "2 h 10 m", climb: "+60 m",
                      climbFloors: 20, highestPoint: "Kaas plateau top, 1,213 m", questsDone: 3, questsTotal: 3,
                      quests: ["Find a bladderwort carpet", "Visit Kumudini lake", "Log 3 flower species"],
                      nextQuest: "come back for the late bloom", findsTrekID: "kaas-plateau",
                      finds: ["Bladderwort carpet", "Smithia flowers", "Indian Pond Heron"], rarestFind: "Indian Pond Heron", steps: "5,300"),
        CompletedTrek(id: "devkund-waterfall", name: "Devkund Waterfall", shortName: "Devkund", ticketImage: "Journey/ticket-front-devkund-waterfall",
                      rarity: .uncommon, date: "27 Sep 2026", distance: "6.8 km", duration: "3 h 20 m", climb: "+120 m",
                      climbFloors: 40, highestPoint: "Plunge pool rim, 410 m", questsDone: 3, questsTotal: 4,
                      quests: ["Reach the plunge pool", "Cross the river safely", "Hear an Indian Pitta", "Back before 2 PM"],
                      nextQuest: "be back before 2 PM", findsTrekID: "devkund-waterfall",
                      finds: ["Crimson Rose", "Indian Pitta", "Wild ginger"], rarestFind: "Indian Pitta", steps: "8,900"),
        CompletedTrek(id: "andharban", name: "Andharban", shortName: "Andharban", ticketImage: "Journey/ticket-front-andharban",
                      rarity: .rare, date: "19 Oct 2026", distance: "13 km", duration: "5 h 50 m", climb: nil,
                      climbFloors: 0, highestPoint: "Pimpri plateau, 650 m", questsDone: 4, questsTotal: 4,
                      quests: ["Walk the full forest trail", "Count 5 waterfalls", "Spot a Malabar whistling thrush", "Finish before dusk"],
                      nextQuest: "try it in the first rains", findsTrekID: "plus-valley",
                      finds: ["Malabar whistling thrush", "Bicoloured frog", "Ground orchids"], rarestFind: "Bicoloured frog", steps: "17,000"),
        CompletedTrek(id: "visapur-fort", name: "Visapur Fort", shortName: "Visapur", ticketImage: "Journey/ticket-front-visapur-fort",
                      backImage: "Journey/ticket-back-visapur-fort",
                      rarity: .rare, date: "22 Nov 2026", distance: "5.5 km", duration: "3 h 05 m", climb: "+150 m",
                      climbFloors: 50, highestPoint: "Visapur top, 1,084 m", questsDone: 3, questsTotal: 4,
                      quests: ["Climb the rock-cut steps", "Find Karvi in bloom", "Spot a Blue Mormon", "Summit before 9 AM"],
                      nextQuest: "summit before 9 AM", findsTrekID: "visapur-fort",
                      finds: ["Karvi in bloom", "Whistling thrush", "Blue Mormon"], rarestFind: "Blue Mormon", steps: "7,200"),
    ]
}

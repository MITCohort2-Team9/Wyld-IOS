import SwiftUI

// Demo content: facts verified OpenStreetMap, SRTM/OpenTopoData and OSRM (via TrekCatalog); crew names,
// walked times and step counts are illustrative, sized to each route's real distance and climb.

// A date for the demo journey.
private func journeyDate(_ day: Int, _ month: Int, _ year: Int = 2026) -> Date {
    Calendar.current.date(from: DateComponents(year: year, month: month, day: day)) ?? .now
}

extension Trek {
    // Looks a trek up by id (every trek lives in `Trek.all`).
    static func byID(_ id: String) -> Trek { all.first { $0.id == id }! }
}

// Scheduled treks: after 16 Dec 2026, in the cool dry season that suits forts.
extension TrekPlan {
    // Oldest first; My Journey sorts them by date.
    static let samples: [TrekPlan] = [
        plan("rajmachi-fort", date: journeyDate(20, 12), start: "6:00 AM", crew: "You + 2",
             crewDetail: "You, Aarav, Neha · all accepted", serial: 33),
        plan("visapur-fort", date: journeyDate(10, 1, 2027), start: "7:00 AM", crew: "You + 3",
             crewDetail: "You, Aarav, Neha, Rohan · all accepted", serial: 34),
    ]

    private static func plan(_ id: String, date: Date, start: String, crew: String, crewDetail: String, serial: Int) -> TrekPlan {
        let trek = Trek.byID(id)
        return TrekPlan(trek: trek, route: trek.facts.routeName, date: date, startTime: start,
                        meetPoint: trek.facts.meetPoint, crewLabel: crew, serial: serial, crewDetail: crewDetail)
    }
}

// Saved treks (no dates on their cards).
extension SavedTrek {
    static let samples: [SavedTrek] = [
        SavedTrek(trek: .byID("harishchandragad"), savedOn: journeyDate(12, 10)),
        SavedTrek(trek: .byID("rajgad-fort"), savedOn: journeyDate(28, 10)),
        SavedTrek(trek: .byID("plus-valley"), savedOn: journeyDate(2, 11)),
    ]
}

// Completed tickets: 2026, before 16 Dec, each in its destination's season. Distances are the
// walked total (there and back, or one way for Andharban) from the route; climb is total ascent.
extension CompletedTrek {
    // Oldest first (top of the stack); Visapur is the newest, at the front.
    static let samples: [CompletedTrek] = [
        CompletedTrek(id: "lohagad-fort", name: "Lohagad Fort", shortName: "Lohagad", ticketImage: "Journey/ticket-front-lohagad-fort",
                      rarity: .common, date: "14 Aug 2026", distance: "3.9 km", duration: "2 h 05 m", climb: "+270 m",
                      climbFloors: 90, highestPoint: "Lohagad, 1,032 m", questsDone: 2, questsTotal: 3,
                      quests: ["Pass all four gates", "Walk out to Vinchu Kata", "Spot a shikra"],
                      nextQuest: "spot a shikra", findsTrekID: "lohagad-fort",
                      finds: ["Shikra", "Plain Tiger", "Kurdu (Celosia)"], rarestFind: "Kurdu (Celosia)", steps: "5,600"),
        CompletedTrek(id: "kaas-plateau", name: "Kaas Plateau", shortName: "Kaas", ticketImage: "Journey/ticket-front-kaas-plateau",
                      rarity: .common, date: "21 Sep 2026", distance: "3.2 km", duration: "2 h 10 m", climb: "+40 m",
                      climbFloors: 13, highestPoint: "Kaas Plateau, 1,213 m", questsDone: 3, questsTotal: 3,
                      quests: ["Find Law's balsam", "Find Smithia", "Log 3 flower species"],
                      nextQuest: "come back for the late bloom", findsTrekID: "kaas-plateau",
                      finds: ["Law's balsam", "Smithia", "Bladderwort"], rarestFind: "Bladderwort", steps: "4,500"),
        CompletedTrek(id: "devkund-waterfall", name: "Devkund Waterfall", shortName: "Devkund", ticketImage: "Journey/ticket-front-devkund-waterfall",
                      rarity: .uncommon, date: "27 Sep 2026", distance: "9.9 km", duration: "3 h 45 m", climb: "+220 m",
                      climbFloors: 73, highestPoint: "Devkund plunge pool, 210 m", questsDone: 3, questsTotal: 4,
                      quests: ["Reach the plunge pool", "Cross the river safely", "Spot a kingfisher", "Back before 2 PM"],
                      nextQuest: "be back before 2 PM", findsTrekID: "devkund-waterfall",
                      finds: ["White-throated kingfisher", "Bicoloured frog", "Crimson Rose"], rarestFind: "Bicoloured frog", steps: "14,000"),
        CompletedTrek(id: "andharban", name: "Andharban", shortName: "Andharban", ticketImage: "Journey/ticket-front-andharban",
                      rarity: .rare, date: "11 Oct 2026", distance: "12.4 km", duration: "4 h 50 m", climb: "+160 m",
                      climbFloors: 53, highestPoint: "Andharban trailhead, 680 m", questsDone: 4, questsTotal: 4,
                      quests: ["Walk the full forest trail", "Reach Hirdi", "Spot a paradise flycatcher", "Finish before dusk"],
                      nextQuest: "try it in the first rains", findsTrekID: "andharban",
                      finds: ["Asian paradise flycatcher", "Blue Mormon", "Fungoid frog"], rarestFind: "Fungoid frog", steps: "17,500"),
        CompletedTrek(id: "visapur-fort", name: "Visapur Fort", shortName: "Visapur", ticketImage: "Journey/ticket-front-visapur-fort",
                      backImage: "Journey/ticket-back-visapur-fort",
                      rarity: .rare, date: "22 Nov 2026", distance: "2.9 km", duration: "1 h 40 m", climb: "+190 m",
                      climbFloors: 63, highestPoint: "Visapur, 1,064 m", questsDone: 3, questsTotal: 4,
                      quests: ["Climb from Gaimukh Khind", "Reach the ramparts", "Spot a serpent eagle", "Top before 9 AM"],
                      nextQuest: "top before 9 AM", findsTrekID: "visapur-fort",
                      finds: ["Karvi shrubs", "Crested serpent eagle", "Common Rose"], rarestFind: "Crested serpent eagle", steps: "4,200"),
    ]
}

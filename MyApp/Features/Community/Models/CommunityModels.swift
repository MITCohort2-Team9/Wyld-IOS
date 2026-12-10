import SwiftUI

// The Community tab's content: trekkers people follow, their trek stories, group treks anyone can
// join, expeditions that collect nature data for researchers, field requests, finds that still need
// a name, and multi-week challenges. Everything here is sample data until there is a backend.

// MARK: - People

// Someone on WYLD. Experts are verified (they can confirm IDs and message the person who logged a find);
// trail leaders host group treks.
struct Trekker: Identifiable, Hashable {
    enum Role: Hashable {
        case explorer
        case trailLeader
        // Verified expert, e.g. "Herpetologist".
        case expert(String)

        var label: String? {
            switch self {
            case .explorer: nil
            case .trailLeader: "Trail leader"
            case .expert(let field): field
            }
        }

        var symbol: String {
            switch self {
            case .explorer: "figure.hiking"
            case .trailLeader: "flag.fill"
            case .expert: "checkmark.seal.fill"
            }
        }

        var isExpert: Bool { if case .expert = self { true } else { false } }
    }

    let id: String
    let name: String
    let role: Role
    let homeBase: String
    let bio: String
    let followers: Int
    let following: Int
    let treksDone: Int
    let kmWalked: Int
    let recordsLogged: Int
    let idsConfirmed: Int
    // Avatar colours (initials on a two-tone gradient).
    let tint: Color

    // Name without an honorific: "Dr. Meera Joshi" → ["Meera", "Joshi"].
    private var nameParts: [Substring] { name.split(separator: " ").filter { $0 != "Dr." } }
    private var honorific: String { name.hasPrefix("Dr. ") ? "Dr. " : "" }
    var firstName: String { String(nameParts.first ?? "") }
    // "Tanvi D." / "Dr. Meera J."
    var shortName: String {
        guard nameParts.count > 1, let last = nameParts.last?.first else { return name }
        return "\(honorific)\(nameParts[0]) \(last)."
    }
    var initials: String { nameParts.prefix(2).compactMap(\.first).map(String.init).joined() }
}

// MARK: - Stories

// A trek story in the feed: photos from the trek, a caption and the finds logged on the way.
struct TrekStory: Identifiable, Hashable {
    let id: String
    let authorID: String
    let trekID: String
    let title: String
    let caption: String
    let photo: String
    let postedAgo: String
    let distance: String
    let duration: String
    let climb: String
    let finds: [StoryFind]
    let cheers: Int
    let comments: Int
}

// A species or feature logged on a trek.
struct StoryFind: Hashable {
    let name: String
    let kind: FindKind
    var verified = false
    // At risk from poaching or collectors: the exact spot is hidden on public maps.
    var sensitive = false
}

// What a find is. Geology counts too, so geologists get data as well as ecologists.
enum FindKind: String, Hashable, CaseIterable {
    case bird, amphibian, reptile, mammal, insect, plant, flower, fungus, rock, water

    var title: String {
        switch self {
        case .bird: "Bird"
        case .amphibian: "Amphibian"
        case .reptile: "Reptile"
        case .mammal: "Mammal"
        case .insect: "Butterfly & insect"
        case .plant: "Plant"
        case .flower: "Wildflower"
        case .fungus: "Fungus"
        case .rock: "Rock & landslide"
        case .water: "Spring & stream"
        }
    }

    var symbol: String {
        switch self {
        case .bird: "bird.fill"
        case .amphibian: "drop.fill"
        case .reptile: "lizard.fill"
        case .mammal: "pawprint.fill"
        case .insect: "ladybug.fill"
        case .plant: "leaf.fill"
        case .flower: "camera.macro"
        case .fungus: "allergens"
        case .rock: "mountain.2.fill"
        case .water: "water.waves"
        }
    }
}

// "Your find on Visapur was the first record of X there since 2009."
struct ImpactStory: Identifiable, Hashable {
    let id: String
    let headline: String
    let detail: String
    let photo: String
    let usedBy: String
}

// MARK: - Group treks

// A group trek on an upcoming date that others can join (open) or ask to join (on request).
struct OpenTrek: Identifiable, Hashable {
    enum Access: Hashable {
        case open
        // The leader approves each person, e.g. because the route needs experience.
        case onRequest(String)
    }

    let id: String
    let trekID: String
    let title: String
    let hostID: String
    let daysAhead: Int
    let startTime: String
    let meetPoint: String
    let pace: String
    let spotsTotal: Int
    let spotsTaken: Int
    let access: Access
    let note: String
    // Member initials shown in the "who's going" row.
    let goingIDs: [String]
    var forCause: String? = nil

    var trek: Trek { .byID(trekID) }
    var date: Date { Calendar.current.date(byAdding: .day, value: daysAhead, to: Calendar.current.startOfDay(for: .now)) ?? .now }
    var spotsLeft: Int { max(spotsTotal - spotsTaken, 0) }
    var needsRequest: Bool { if case .onRequest = access { true } else { false } }
}

// MARK: - Expeditions & projects

// A volunteer expedition: a group trek whose purpose is to collect flora, fauna or geology
// data on a trail, led or requested by a verified expert.
struct Expedition: Identifiable, Hashable {
    let id: String
    let title: String
    let trekID: String
    let leadID: String
    let daysAhead: Int
    let startTime: String
    let purpose: String
    let whatYouDo: [String]
    let lookFor: [StoryFind]
    let volunteersNeeded: Int
    let volunteersSignedUp: Int
    let skillLevel: String

    var trek: Trek { .byID(trekID) }
    var date: Date { Calendar.current.date(byAdding: .day, value: daysAhead, to: Calendar.current.startOfDay(for: .now)) ?? .now }
    var spotsLeft: Int { max(volunteersNeeded - volunteersSignedUp, 0) }
}

// A long-running group survey many trekkers contribute to, e.g. "Monsoon amphibian count 2027".
struct SurveyProject: Identifiable, Hashable {
    let id: String
    let title: String
    let season: String
    let leadID: String
    let summary: String
    let photo: String
    let records: Int
    let goal: Int
    let contributors: Int
    let trails: [String]
    let kind: FindKind
    // Records per month across the survey's season so far.
    let monthly: [(label: String, value: Int)]

    static func == (a: Self, b: Self) -> Bool { a.id == b.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

// "Wanted on this trail": a researcher asks trekkers to look for something.
struct FieldRequest: Identifiable, Hashable {
    let id: String
    let what: String
    let trekID: String
    let window: String
    let why: String
    let requesterID: String
    let kind: FindKind
    let reports: Int

    var trek: Trek { .byID(trekID) }
}

// A find logged without a confident name. Others suggest names; an expert can confirm.
struct UnidentifiedFind: Identifiable, Hashable {
    struct Suggestion: Hashable {
        let name: String
        let votes: Int
        var confirmedByID: String? = nil
    }

    let id: String
    let photo: String
    let loggedByID: String
    let trekID: String
    let loggedAgo: String
    let note: String
    let kind: FindKind
    let suggestions: [Suggestion]
    var sensitive = false
    // An expert's question to the person who logged it.
    var expertQuestion: (expertID: String, text: String)? = nil

    var trek: Trek { .byID(trekID) }
    var confirmed: Suggestion? { suggestions.first { $0.confirmedByID != nil } }

    static func == (a: Self, b: Self) -> Bool { a.id == b.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

// MARK: - Challenges

// A multi-week challenge: one trek a week, with a reason behind it.
struct TrekChallenge: Identifiable, Hashable {
    struct Week: Hashable {
        let trekID: String
        let task: String
        var trek: Trek { .byID(trekID) }
    }

    let id: String
    let title: String
    let durationLabel: String
    let tagline: String
    // Why the challenge exists: the motive behind it.
    let motive: String
    // The story that inspired it.
    let inspiration: String
    let startsInDays: Int
    let weeks: [Week]
    let participants: Int
    let stampTitle: String
    let stampColor: Color
    let photo: String
    let cause: String

    var startDate: Date { Calendar.current.date(byAdding: .day, value: startsInDays, to: Calendar.current.startOfDay(for: .now)) ?? .now }
    var totalKm: Double { weeks.reduce(0) { $0 + $1.trek.facts.distanceKm } }
}

// MARK: - Shared formatting

enum CommunityDate {
    // "SAT" / "13" / "DEC" for date stamps.
    static func parts(_ date: Date) -> (weekday: String, day: String, month: String) {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_IN")
        f.dateFormat = "EEE"; let w = f.string(from: date).uppercased()
        f.dateFormat = "d"; let d = f.string(from: date)
        f.dateFormat = "MMM"; let m = f.string(from: date).uppercased()
        return (w, d, m)
    }

    // "Sat 13 Dec".
    static func short(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_IN")
        f.dateFormat = "EEE d MMM"
        return f.string(from: date)
    }

    // "This Saturday", "Next Sunday", "In 3 weeks".
    static func relative(_ date: Date) -> String {
        let days = Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: .now), to: date).day ?? 0
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_IN")
        f.dateFormat = "EEEE"
        switch days {
        case ..<1: return "Today"
        case 1: return "Tomorrow"
        case 2...6: return "This \(f.string(from: date))"
        case 7...13: return "Next \(f.string(from: date))"
        default: return "In \(days / 7) weeks"
        }
    }
}

// The first Saturday after today, plus `weeks`, as days from today (sample dates stay upcoming).
func daysToSaturday(plusWeeks weeks: Int = 0, sunday: Bool = false) -> Int {
    let weekday = Calendar.current.component(.weekday, from: .now)   // 1 = Sunday … 7 = Saturday
    var days = (7 - weekday + 7) % 7
    if days == 0 { days = 7 }
    return days + weeks * 7 + (sunday ? 1 : 0)
}

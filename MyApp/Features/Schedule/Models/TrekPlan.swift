import SwiftUI
import Observation

// A trek the person has scheduled. Shown on its Trek Ticket and in My Journey › Scheduled.
struct TrekPlan: Identifiable, Hashable {
    var id = UUID()
    let trek: Trek
    let route: String
    let date: Date
    let startTime: String
    let meetPoint: String
    let crewLabel: String
    let serial: Int
    // Figma artwork for the sample passes; every plan is drawn as a `TrekTicketView`.
    var stackImage: String? = nil
    var detailImage: String? = nil
    var crewDetail: String? = nil
    // The last group crew, kept while the plan is switched to "Just me" so switching
    // back to "Group trek" brings the same people back.
    var rememberedCrew: [String] = []
    // The crew line that went with it ("You, Aarav, Neha · all accepted").
    var rememberedCrewDetail: String? = nil
}

// MARK: - Just me / Group trek
//
// People join a group trek only through its invite link (TrekInvite), never by typing a
// name. A group trek can have no one else on it yet: it stays a group trek.

extension TrekPlan {
    // Most people a group trek can have besides you.
    static let maxCrew = 8
    // Crew label of a group trek no one has joined yet.
    static let emptyGroupLabel = "Group trek"

    // True for a group trek.
    var isGroup: Bool { crewLabel != "Just you" }

    // The other people's names, in order (empty for "Just me" or before anyone joins).
    var crewNames: [String] { crewMembers.map(\.name) }

    // "Just you", "Group trek" (no one yet) or "You + 3".
    static func crewLabel(count: Int, group: Bool = true) -> String {
        if count > 0 { return "You + \(count)" }
        return group ? emptyGroupLabel : "Just you"
    }

    // Trims names and drops blanks, "You" and the characters the crew line uses as separators.
    static func cleanCrew(_ names: [String]) -> [String] {
        let cleaned = names
            .map { $0.replacingOccurrences(of: ",", with: " ").replacingOccurrences(of: "·", with: " ") }
            .map { $0.split(separator: " ", omittingEmptySubsequences: true).joined(separator: " ") }
            .filter { !$0.isEmpty && $0.caseInsensitiveCompare("you") != .orderedSame }
        return Array(cleaned.prefix(maxCrew))
    }

    // The same plan with this crew, as a group trek (`group: true`) or "Just me".
    // A "Just me" plan has no crew; the group's crew is kept aside so it can come back.
    func withCrew(_ names: [String], group: Bool) -> TrekPlan {
        let crew = group ? Self.cleanCrew(names) : []
        if crew == crewNames && isGroup == group { return self }
        // Going solo keeps the current crew line; coming back to the same crew restores it.
        let keptDetail = isGroup ? crewDetail : rememberedCrewDetail
        let detail: String? = crew.isEmpty ? nil
            : (crew == rememberedCrew && rememberedCrewDetail != nil) ? rememberedCrewDetail
            : "You, \(crew.joined(separator: ", ")) · joined from your invite"
        return TrekPlan(id: id, trek: trek, route: route, date: date, startTime: startTime, meetPoint: meetPoint,
                        crewLabel: Self.crewLabel(count: crew.count, group: group), serial: serial,
                        stackImage: stackImage, detailImage: detailImage,
                        crewDetail: detail,
                        rememberedCrew: group ? crew : (isGroup ? crewNames : rememberedCrew),
                        rememberedCrewDetail: group ? detail : keptDetail)
    }

    // "Just me": keeps the crew aside so it can come back.
    func asSolo() -> TrekPlan { withCrew([], group: false) }

    // "Group trek": the crew it had before, if any.
    func asGroup() -> TrekPlan {
        if isGroup { return self }
        return withCrew(rememberedCrew, group: true)
    }

    // Who's on the group trek, or who was before it was switched to "Just me".
    var groupCrewNames: [String] { isGroup ? crewNames : rememberedCrew }
}

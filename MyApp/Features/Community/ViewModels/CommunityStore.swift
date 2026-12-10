import SwiftUI
import Observation

// The Community tab's sections.
enum CommunitySection: String, CaseIterable, Identifiable {
    case stories = "Stories"
    case treks = "Treks"
    case expeditions = "For nature"
    case challenges = "Challenges"
    var id: String { rawValue }
}

// Screens pushed inside the Community tab.
enum CommunityRoute: Hashable {
    case trekker(String)
    case openTrek(String)
    case expedition(String)
    case project(String)
    case needsID(String)
    case challenge(String)
    case trail(String)
}

// What the person has done in Community: who they follow, what they joined, cheered or suggested.
// Local only for now; joining a trek or expedition also files a pass into My Journey.
@Observable
final class CommunityStore {
    var section: CommunitySection = .stories
    var path: [CommunityRoute] = []

    var following: Set<String> = ["tanvi", "meera"]
    var cheered: Set<String> = []
    var joinedTreks: Set<String> = []
    var requestedTreks: Set<String> = []
    var volunteered: Set<String> = []
    var joinedChallenges: Set<String> = []
    var joinedProjects: Set<String> = []
    // Field requests added to the person's next trek as a quest.
    var pinnedRequests: Set<String> = []
    // Name the person suggested for a find that needs an ID.
    var suggestions: [String: String] = [:]

    func isFollowing(_ id: String) -> Bool { following.contains(id) }

    func toggleFollow(_ id: String) {
        if following.contains(id) { following.remove(id) } else { following.insert(id) }
    }

    func toggleCheer(_ storyID: String) {
        if cheered.contains(storyID) { cheered.remove(storyID) } else { cheered.insert(storyID) }
    }

    func togglePin(_ requestID: String) {
        if pinnedRequests.contains(requestID) { pinnedRequests.remove(requestID) } else { pinnedRequests.insert(requestID) }
    }

    // Followers shown on a profile, counting the person if they follow.
    func followers(of t: Trekker) -> Int {
        let base = t.followers - (CommunitySamples.trekkersFollowedAtStart.contains(t.id) ? 1 : 0)
        return base + (isFollowing(t.id) ? 1 : 0)
    }

    // Upcoming group treks hosted by this person.
    func openTreks(hostedBy id: String) -> [OpenTrek] {
        CommunitySamples.openTreks.filter { $0.hostID == id }
    }

    // Stories from people the person follows come first.
    var feed: [TrekStory] {
        let all = CommunitySamples.stories
        return all.filter { following.contains($0.authorID) } + all.filter { !following.contains($0.authorID) }
    }

    // Joins an open trek (or a volunteer expedition): files a pass into My Journey › Scheduled.
    func join(_ trek: OpenTrek, appState: AppState) {
        guard !joinedTreks.contains(trek.id) else { return }
        joinedTreks.insert(trek.id)
        let host = CommunitySamples.trekker(trek.hostID)
        appState.scheduled.append(TrekPlan(
            trek: trek.trek, route: trek.trek.facts.routeName, date: trek.date, startTime: trek.startTime,
            meetPoint: trek.meetPoint, crewLabel: "Group · \(trek.spotsTaken + 1)",
            serial: appState.nextSerial(), crewDetail: "Led by \(host.name) · \(trek.spotsTaken + 1) going"))
    }

    func request(_ trek: OpenTrek) { requestedTreks.insert(trek.id) }

    func volunteer(_ e: Expedition, appState: AppState) {
        guard !volunteered.contains(e.id) else { return }
        volunteered.insert(e.id)
        let lead = CommunitySamples.trekker(e.leadID)
        appState.scheduled.append(TrekPlan(
            trek: e.trek, route: e.trek.facts.routeName, date: e.date, startTime: e.startTime,
            meetPoint: e.trek.facts.meetPoint, crewLabel: "Expedition · \(e.volunteersSignedUp + 1)",
            serial: appState.nextSerial(), crewDetail: "\(e.title) · led by \(lead.name)"))
    }
}

extension CommunitySamples {
    // The sample follower counts already include the person for these.
    static let trekkersFollowedAtStart: Set<String> = ["tanvi", "meera"]
}

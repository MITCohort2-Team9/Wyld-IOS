import Foundation

// An invite link to a scheduled trek, like a chat-app invite link.
// There's no WYLD server yet, so the link itself carries the trek: which trek, route,
// date, start time and who sent it. Opening it in WYLD shows "Join trek", which adds the
// trek to the friend's Scheduled. (The sender isn't told who joined: that needs group sync.)
//
//   wyld://join?p=<plan id>&t=rajmachi-fort&r=Kondivade&d=2026-12-20&s=6:00%20AM&h=Aarav
struct TrekInvite: Identifiable, Hashable {
    let planID: UUID
    let trek: Trek
    let route: String
    let date: Date
    let startTime: String
    let host: String

    var id: UUID { planID }

    static let scheme = "wyld"
    private static let host = "join"

    // Short code shown with the link ("8F3A-21C0").
    var code: String {
        let raw = planID.uuidString.replacingOccurrences(of: "-", with: "").prefix(8)
        return "\(raw.prefix(4))-\(raw.suffix(4))"
    }

    // The invite for a plan, sent by `host` (the person's profile name).
    init(plan: TrekPlan, host: String) {
        planID = plan.id
        trek = plan.trek
        route = plan.route
        date = plan.date
        startTime = plan.startTime
        self.host = host
    }

    // Reads a wyld://join link. Returns nil for anything else, or for a trek this app doesn't have.
    init?(url: URL) {
        guard url.scheme?.lowercased() == Self.scheme, url.host()?.lowercased() == Self.host,
              let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems else { return nil }
        func value(_ name: String) -> String? {
            items.first { $0.name == name }?.value?.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        guard let idText = value("p"), let planID = UUID(uuidString: idText),
              let trekID = value("t"), let trek = Trek.all.first(where: { $0.id == trekID }),
              let dayText = value("d"), let date = Self.dayFormatter.date(from: dayText) else { return nil }
        self.planID = planID
        self.trek = trek
        // A route this version doesn't know falls back to the trek's first one.
        let route = value("r") ?? ""
        self.route = trek.routes.contains(route) ? route : trek.routes[0]
        let time = value("s") ?? ""
        startTime = time.isEmpty ? "6:30 AM" : String(time.prefix(12))
        let name = TrekPlan.cleanCrew([value("h") ?? ""]).first ?? "A friend"
        host = String(name.prefix(40))
        self.date = date
    }

    var url: URL {
        var c = URLComponents()
        c.scheme = Self.scheme
        c.host = Self.host
        c.queryItems = [
            URLQueryItem(name: "p", value: planID.uuidString),
            URLQueryItem(name: "t", value: trek.id),
            URLQueryItem(name: "r", value: route),
            URLQueryItem(name: "d", value: Self.dayFormatter.string(from: date)),
            URLQueryItem(name: "s", value: startTime),
            URLQueryItem(name: "h", value: host),
        ]
        return c.url ?? URL(string: "\(Self.scheme)://\(Self.host)")!
    }

    // The text sent with the link.
    var shareMessage: String {
        let day = date.formatted(.dateTime.weekday(.wide).day().month(.wide))
        return "Join me on \(trek.name) (\(route) route), \(day) at \(startTime). Open this in the WYLD app to add the trek:"
    }

    // The plan the friend gets when they join: the same trek, with the sender in their crew.
    func plan(serial: Int) -> TrekPlan {
        TrekPlan(id: planID, trek: trek, route: route, date: date, startTime: startTime, meetPoint: trek.meetPoint,
                 crewLabel: TrekPlan.crewLabel(count: 1), serial: serial,
                 crewDetail: "You, \(host) · joined from an invite")
    }

    // "2026-12-20", in the device's calendar and time zone.
    private static let dayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.calendar = Calendar(identifier: .gregorian)
        f.timeZone = .current
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()
}

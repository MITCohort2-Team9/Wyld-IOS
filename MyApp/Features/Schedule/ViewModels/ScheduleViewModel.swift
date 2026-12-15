import SwiftUI
import Observation

// The choices on the Schedule sheet: route, date, start time, who's going and reminder.
@Observable
final class ScheduleViewModel {
    let trek: Trek

    // Index into trek.routes.
    var route: Int
    var date: Date = ScheduleViewModel.nextSunday()
    // One of the time chips, or "Custom".
    var time = "6:30 AM"
    // Used when "Custom" is picked.
    var customTime = Calendar.current.date(bySettingHour: 6, minute: 0, second: 0, of: .now) ?? .now
    var isGroup = false
    // The plan's id, fixed up front so the invite link shared before scheduling points at it.
    var planID = UUID()
    // The other people on a group trek (used only when isGroup is on).
    // People join only from the invite link, so a new plan starts with no one else.
    var crewNames: [String] = []
    var reminder = "Evening before"

    // The start time chips, in order.
    let times = ["5:30 AM", "6:30 AM", "7:30 AM", "Custom"]

    // The initial values prefill the sheet when editing an existing plan (My Journey › Edit plan).
    init(trek: Trek, initialRoute: Int, initialDate: Date? = nil, initialTime: String? = nil, initialGroup: Bool? = nil,
         initialCrew: [String]? = nil, planID: UUID? = nil) {
        self.trek = trek
        if let planID { self.planID = planID }
        route = min(max(initialRoute, 0), trek.routes.count - 1)
        if let initialGroup { isGroup = initialGroup }
        if let initialCrew { crewNames = initialCrew }
        if let initialDate { date = Calendar.current.startOfDay(for: initialDate) }
        if let initialTime {
            if ["5:30 AM", "6:30 AM", "7:30 AM"].contains(initialTime) {
                time = initialTime
            } else {
                // A time that isn't one of the chips is shown as "Custom" with that time.
                let f = DateFormatter()
                f.locale = Locale(identifier: "en_US_POSIX")
                f.dateFormat = "h:mm a"
                time = "Custom"
                if let d = f.date(from: initialTime),
                   let custom = Calendar.current.date(bySettingHour: Calendar.current.component(.hour, from: d),
                                                      minute: Calendar.current.component(.minute, from: d), second: 0, of: .now) {
                    customTime = custom
                }
            }
        }
    }

    // Builds the trek plan (and its ticket) from the current choices.
    func makePlan(serial: Int) -> TrekPlan {
        let startLabel: String
        if time == "Custom" {
            startLabel = customTime.formatted(date: .omitted, time: .shortened)
        } else {
            startLabel = time
        }
        let plan = TrekPlan(
            id: planID,
            trek: trek,
            route: trek.routes[route],
            date: date,
            startTime: startLabel,
            meetPoint: trek.meetPoint,
            crewLabel: "Just you",
            serial: serial
        )
        return plan.withCrew(crewNames, group: isGroup)
    }

    // The invite link for the plan as it stands now.
    func invite(host: String, serial: Int) -> TrekInvite {
        TrekInvite(plan: makePlan(serial: serial), host: host)
    }

    // "You + 3 invited"
    var crewSummary: String {
        let count = TrekPlan.cleanCrew(crewNames).count
        return count == 0 ? "Invite with a link" : "You + \(count)"
    }

    // Default date: the next Sunday after today.
    static func nextSunday() -> Date {
        let cal = Calendar.current
        let today = cal.startOfDay(for: .now)
        return cal.nextDate(after: today, matching: DateComponents(weekday: 1), matchingPolicy: .nextTime) ?? today
    }
}

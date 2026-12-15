import SwiftUI
import Observation

// Navigation and layout for the My Journey tab: which screens are pushed and stack vs grid.
@Observable
final class MyJourneyViewModel {
    // Screens pushed on the My Journey stack.
    var path: [JourneyRoute] = []
    // Grid layout instead of the stacks.
    var showsGrid = false

    // True when a pushed screen needs the tab bar hidden (pass detail and directions).
    var pathHidesTabBar: Bool {
        path.contains { route in
            switch route {
            case .passDetail, .directions: true
            case .atlas, .stamps: false
            }
        }
    }

    // Pushes a screen unless it's already open; then it pops back to it instead, so nothing is stacked twice.
    func push(_ route: JourneyRoute) {
        if let i = path.firstIndex(of: route) {
            path.removeSubrange((i + 1)...)
        } else {
            path.append(route)
        }
    }

    // Completed tickets for the deck and grid, newest first: every filed trek, so a new one joins the front of the stack.
    func completedTickets(from completed: [CompletedTrek]) -> [TrekTicket] {
        completed.enumerated()
            .map { i, trek in trek.journeyTicket(number: CompletedTrek.firstSampleNumber + i) }
            .reversed()
    }

    // Stamps › map button: shows the Atlas in place of Stamps rather than stacking them.
    func replaceTop(with route: JourneyRoute) {
        if path.contains(route) { push(route); return }
        if !path.isEmpty { path.removeLast() }
        path.append(route)
    }
}

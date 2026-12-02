import SwiftUI
import EventKit
import EventKitUI

// System "New Event" editor, prefilled. Runs out of process on iOS 17+, so no calendar permission is needed.
struct CalendarEventEditor: UIViewControllerRepresentable {
    let scheduled: TrekPlan
    let onFinish: (Bool) -> Void

    // Receives the Save / Cancel result.
    func makeCoordinator() -> Coordinator { Coordinator(onFinish: onFinish) }

    // Creates the event: trek name, date, start time and meet point.
    func makeUIViewController(context: Context) -> EKEventEditViewController {
        let store = EKEventStore()
        let event = EKEvent(eventStore: store)
        event.title = "Trek: \(scheduled.trek.name)"
        event.location = scheduled.meetPoint
        event.notes = "\(scheduled.route) route · \(scheduled.crewLabel) · WYLD boarding pass № \(String(format: "%03d", scheduled.serial))"
        let cal = Calendar.current
        let parts = parseTime(scheduled.startTime)
        let start = cal.date(bySettingHour: parts.hour, minute: parts.minute, second: 0, of: scheduled.date) ?? scheduled.date
        event.startDate = start
        event.endDate = start.addingTimeInterval(5 * 3600)
        let controller = EKEventEditViewController()
        controller.eventStore = store
        controller.event = event
        controller.editViewDelegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ uiViewController: EKEventEditViewController, context: Context) {}

    // "6:30 AM" → (6, 30). Falls back to 6:00.
    private func parseTime(_ s: String) -> (hour: Int, minute: Int) {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "h:mm a"
        guard let d = f.date(from: s) else { return (6, 0) }
        let c = Calendar.current.dateComponents([.hour, .minute], from: d)
        return (c.hour ?? 6, c.minute ?? 0)
    }

    // Tells the pass screen whether the event was saved.
    final class Coordinator: NSObject, EKEventEditViewDelegate {
        let onFinish: (Bool) -> Void
        init(onFinish: @escaping (Bool) -> Void) { self.onFinish = onFinish }

        func eventEditViewController(_ controller: EKEventEditViewController, didCompleteWith action: EKEventEditViewAction) {
            onFinish(action == .saved)
        }
    }
}

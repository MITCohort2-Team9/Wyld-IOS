import SwiftUI
import EventKit
import EventKitUI

/// "You're going to <trek>" (Figma SW/03 · recording 0:27–0:31).
/// The pass drops in from above on a spring and settles at a slight tilt, then the
/// confirmation list fades up line by line. Buttons: View in My Journey / Add to calendar.
struct PassIssuedView: View {
    let scheduled: ScheduledTrek
    let onClose: () -> Void
    let onViewInJourney: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var passLanded = false
    @State private var visibleLines = 0
    @State private var showCalendar = false
    @State private var addedToCalendar = false

    private var trek: Trek { scheduled.trek }

    private var lines: [String] {
        var out = ["Added to My Journey · Scheduled"]
        if let eve = Calendar.current.date(byAdding: .day, value: -1, to: scheduled.date) {
            out.append("Reminder set for \(eve.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))), 7:00 PM")
        }
        if scheduled.crewLabel != "Just you" { out.append("3 invites sent with this pass") }
        return out
    }

    var body: some View {
        ZStack {
            TrekPhotoView(imageName: trek.photo.imageNames[0])
                .blur(radius: 40).scaleEffect(1.3)
                .ignoresSafeArea()
            Color.white.opacity(0.55).ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    GlassCircleButton(systemImage: "xmark", action: onClose)
                        .accessibilityLabel("Close")
                    Spacer()
                }
                .padding(.horizontal, 16)

                Text("You're going to \(trek.name)")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundStyle(Color.wyld.textPrimary)
                    .multilineTextAlignment(.center)
                    .padding(.top, 18)
                Text("\(scheduled.date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))) · \(scheduled.startTime) · \(scheduled.meetPoint)")
                    .font(.system(size: 14))
                    .foregroundStyle(Color.wyld.textSecondary)
                    .padding(.top, 6)

                BoardingPassView(scheduled: scheduled)
                    .padding(.horizontal, 20)
                    .padding(.top, 28)
                    .rotationEffect(.degrees(passLanded ? -2 : -9))
                    .offset(y: passLanded ? 0 : -520)
                    .opacity(passLanded ? 1 : 0)

                VStack(alignment: .leading, spacing: 10) {
                    ForEach(Array(lines.enumerated()), id: \.offset) { i, line in
                        if i < visibleLines {
                            Label {
                                Text(line).font(.system(size: 14)).foregroundStyle(Color.wyld.textPrimary)
                            } icon: {
                                Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.wyld.forest)
                            }
                            .transition(.opacity.combined(with: .offset(y: 8)))
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .background(.white, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .padding(.horizontal, 20)
                .padding(.top, 24)
                .opacity(visibleLines > 0 ? 1 : 0)

                Spacer()

                VStack(spacing: 10) {
                    PrimaryCapsuleButton(title: "VIEW IN MY JOURNEY", action: onViewInJourney)
                    PrimaryCapsuleButton(title: addedToCalendar ? "ADDED TO CALENDAR" : "ADD TO CALENDAR", isFilled: false) {
                        showCalendar = true
                    }
                    .disabled(addedToCalendar)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 8)
            }
            .padding(.top, 8)
        }
        .sensoryFeedback(.success, trigger: passLanded)
        .task { await playEntrance() }
        .sheet(isPresented: $showCalendar) {
            CalendarEventEditor(scheduled: scheduled) { saved in
                showCalendar = false
                if saved { addedToCalendar = true }
            }
            .ignoresSafeArea()
        }
    }

    private func playEntrance() async {
        try? await Task.sleep(for: .milliseconds(150))
        withAnimation(reduceMotion ? .easeOut(duration: 0.25) : .spring(duration: 0.7, bounce: 0.28)) {
            passLanded = true
        }
        try? await Task.sleep(for: .milliseconds(500))
        for _ in lines.indices {
            withAnimation(.easeOut(duration: 0.3)) { visibleLines += 1 }
            try? await Task.sleep(for: .milliseconds(180))
        }
    }
}

/// System "New Event" editor, prefilled. Runs out of process on iOS 17+, so no calendar permission is needed.
struct CalendarEventEditor: UIViewControllerRepresentable {
    let scheduled: ScheduledTrek
    let onFinish: (Bool) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onFinish: onFinish) }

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

    /// "6:30 AM" → (6, 30). Falls back to 6:00.
    private func parseTime(_ s: String) -> (hour: Int, minute: Int) {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "h:mm a"
        guard let d = f.date(from: s) else { return (6, 0) }
        let c = Calendar.current.dateComponents([.hour, .minute], from: d)
        return (c.hour ?? 6, c.minute ?? 0)
    }

    final class Coordinator: NSObject, EKEventEditViewDelegate {
        let onFinish: (Bool) -> Void
        init(onFinish: @escaping (Bool) -> Void) { self.onFinish = onFinish }

        func eventEditViewController(_ controller: EKEventEditViewController, didCompleteWith action: EKEventEditViewAction) {
            onFinish(action == .saved)
        }
    }
}

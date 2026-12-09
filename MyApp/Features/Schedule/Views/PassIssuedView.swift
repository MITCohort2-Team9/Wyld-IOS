import SwiftUI
import EventKit
import EventKitUI

// "You're going to <trek>" screen after scheduling (Figma SW/03). The Trek Ticket drops in,
// the details fade in line by line, then View in My Journey or Add to calendar.
struct PassIssuedView: View {
    let scheduled: TrekPlan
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
        if scheduled.crewLabel != "Just you" { out.append("3 invites sent with this ticket") }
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
                    PhotoGlassButton(systemImage: "xmark", action: onClose)
                        .accessibilityLabel("Close")
                    Spacer()
                }
                .padding(.horizontal, 16)

                Text("You're going to \(trek.name)")
                    .font(WyldType.display(30, relativeTo: .title))
                    .foregroundStyle(Color.wyld.textPrimary)
                    .multilineTextAlignment(.center)
                    .padding(.top, 18)
                Text("\(scheduled.date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))) · \(scheduled.startTime) · \(scheduled.meetPoint)")
                    .font(NewspaperFont.system(size: 14))
                    .foregroundStyle(Color.wyld.textSecondary)
                    .padding(.top, 6)

                TrekTicketView(scheduled: scheduled)
                    .padding(.horizontal, 20)
                    .padding(.top, 28)
                    .rotationEffect(.degrees(passLanded ? -2 : -9))
                    .offset(y: passLanded ? 0 : -520)
                    .opacity(passLanded ? 1 : 0)

                VStack(alignment: .leading, spacing: 10) {
                    ForEach(Array(lines.enumerated()), id: \.offset) { i, line in
                        if i < visibleLines {
                            Label {
                                Text(line).font(NewspaperFont.system(size: 14)).foregroundStyle(Color.wyld.textPrimary)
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

    // Drops the pass in, then shows the lines one at a time.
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

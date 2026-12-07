import SwiftUI

// A scheduled pass (Figma PS/01) with Directions, Edit plan and Start trek.
struct PassDetailView: View {
    let passID: UUID
    let onDirections: () -> Void

    @Environment(AppState.self) private var appState
    @Environment(AppEnvironment.self) private var trekEnvironment
    @Environment(\.dismiss) private var dismiss
    @State private var editing = false
    // The trek flow shows full screen while this is set.
    @State private var trekRun: TrekRun?

    private var pass: TrekPlan? { appState.scheduled.first { $0.id == passID } }

    var body: some View {
        ZStack(alignment: .topLeading) {
            JourneyStyle.background.ignoresSafeArea()
            if let pass { content(pass) }
        }
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .swipeBackEnabled()
        .onChange(of: pass == nil) { _, missing in if missing { dismiss() } }
    }

    // The pass, its details and the buttons.
    private func content(_ pass: TrekPlan) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: 12) {
                JourneyCircleButton(systemImage: "chevron.left", size: 40, fill: .white.opacity(0.16), label: "Back") { dismiss() }
                Text(pass.trek.name)
                    .font(WyldType.display(32, relativeTo: .title))
                    .foregroundStyle(JourneyStyle.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .padding(.top, 2)
                    .accessibilityAddTraits(.isHeader)
            }
            .padding(.leading, 16)
            .padding(.trailing, 20)

            Text(subtitle(pass))
                .font(.system(size: 14))
                .foregroundStyle(JourneyStyle.text.opacity(0.7))
                .padding(.leading, 20)
                .padding(.top, 6)

            passArt(pass)
                .frame(width: 359, height: 183)
                .frame(maxWidth: .infinity)
                .shadow(color: .black.opacity(0.45), radius: 18, y: 8)
                .padding(.top, 39)

            VStack(spacing: 8) {
                infoRow("Crew", pass.crewDetail ?? (pass.crewLabel == "Just you" ? "Just you" : "\(pass.crewLabel) · invites sent"))
                infoRow("Offline map", "Downloaded · 42 MB")
                infoRow("Last light", "18:04 · start back by 15:30")
                infoRow("Weather", "Sample forecast — check before you leave")
            }
            .padding(.horizontal, 20)
            .padding(.top, 27)

            Spacer(minLength: 16)

            HStack(spacing: 13) {
                JourneyCapsuleButton(title: "Directions", width: 170, height: 48, fill: JourneyStyle.glass,
                                     font: .system(size: 16, weight: .semibold), action: onDirections)
                JourneyCapsuleButton(title: "Edit plan", width: 170, height: 48, fill: JourneyStyle.glass,
                                     font: .system(size: 16, weight: .semibold)) { editing = true }
            }
            .frame(maxWidth: .infinity)

            JourneyCapsuleButton(title: isResumable(pass) ? "Resume trek" : "Start trek", height: 54,
                                 font: .system(size: 16, weight: .semibold)) { trekRun = appState.run(for: pass) }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 8)
        }
        .sheet(isPresented: $editing) {
            ScheduleSheet(trek: pass.trek,
                          initialRoute: pass.trek.routes.firstIndex(of: pass.route) ?? 0,
                          initialDate: pass.date,
                          initialTime: pass.startTime,
                          initialGroup: pass.crewLabel != "Just you") { edited in
                appState.replaceScheduled(TrekPlan(
                    id: pass.id, trek: edited.trek, route: edited.route, date: edited.date,
                    startTime: edited.startTime, meetPoint: edited.meetPoint, crewLabel: edited.crewLabel,
                    serial: pass.serial, crewDetail: edited.crewLabel == pass.crewLabel ? pass.crewDetail : nil
                ))
                editing = false
            }
        }
        .fullScreenCover(item: $trekRun) { run in
            TrekFlowView(run: run) { exit in leave(run, exit) }
        }
    }

    // True when this pass has a trek already running (also after a relaunch, when
    // Active Trek restores the unfinished session from disk).
    private func isResumable(_ pass: TrekPlan) -> Bool {
        if appState.activeRun?.pass.id == pass.id && appState.activeRun?.hasStarted == true { return true }
        return trekEnvironment.trekInProgress?.trailID == pass.trek.id
    }

    // Handles how the trek flow was left: closes it first, then files the trek or switches tab.
    private func leave(_ run: TrekRun, _ exit: TrekFlowExit) {
        trekRun = nil
        switch exit {
        case .leave:
            break   // tracking keeps running; the pass shows "Resume trek"
        case .cancel:
            if !run.hasStarted { appState.activeRun = nil }
        case .file:
            Task {
                try? await Task.sleep(for: .milliseconds(350))
                appState.file(run, animated: true)
            }
        case .planNext:
            appState.file(run, animated: false)
            appState.tab = .discover
        case .partial:
            Task {
                try? await Task.sleep(for: .milliseconds(350))
                appState.filePartial(run)
            }
        }
    }

    // The pass artwork, or a drawn pass for ones made in the app.
    @ViewBuilder private func passArt(_ pass: TrekPlan) -> some View {
        if let image = pass.detailImage {
            Image(image).resizable().accessibilityLabel("\(pass.trek.name) boarding pass")
        } else {
            BoardingPassView(scheduled: pass).frame(width: 359)
        }
    }

    // A label with its value.
    private func infoRow(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.system(size: 12)).foregroundStyle(JourneyStyle.text.opacity(0.6))
            Text(value).font(.system(size: 14, weight: .semibold)).foregroundStyle(JourneyStyle.text).lineLimit(1)
        }
        .padding(.horizontal, 14)
        .frame(maxWidth: .infinity, minHeight: 50, alignment: .leading)
        .background(JourneyStyle.infoRow, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    // "Today · meet 06:30 at Malavli station"
    private func subtitle(_ pass: TrekPlan) -> String {
        let cal = Calendar.current
        let day = cal.isDateInToday(pass.date) ? "Today"
            : cal.isDateInTomorrow(pass.date) ? "Tomorrow"
            : pass.date.journeyDay
        return "\(day) · meet \(Self.twentyFourHour(pass.startTime)) at \(pass.meetPoint)"
    }

    // "6:30 AM" → "06:30".
    static func twentyFourHour(_ time: String) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "h:mm a"
        guard let d = f.date(from: time) else { return time }
        f.dateFormat = "HH:mm"
        return f.string(from: d)
    }
}

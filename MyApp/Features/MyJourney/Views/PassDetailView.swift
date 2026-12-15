import SwiftUI

// A scheduled pass (Figma PS/01) with Directions, Edit plan and Start trek.
struct PassDetailView: View {
    let passID: UUID
    let onDirections: () -> Void

    @Environment(AppState.self) private var appState
    @Environment(AppEnvironment.self) private var trekEnvironment
    @Environment(UserProfile.self) private var profile
    @Environment(\.dismiss) private var dismiss
    @State private var editing = false
    // Crew editor (group trek names), and whether it was opened from Start trek.
    @State private var editingCrew = false
    @State private var crewEditSaved = false
    @State private var startAfterCrewEdit = false
    // "Who's going on this trek?" before a new trek starts.
    @State private var askWhoIsGoing = false
    // What to do once that dialog has finished closing (presenting during its dismissal
    // makes SwiftUI re-show the dialog and close the trek again).
    @State private var afterWhoIsGoing: AfterWhoIsGoing?
    private enum AfterWhoIsGoing { case start, editCrew }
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
                .font(AppFont.system(size: 14))
                .foregroundStyle(JourneyStyle.text.opacity(0.7))
                .padding(.leading, 20)
                .padding(.top, 6)

            passArt(pass)
                .frame(width: 359, height: 183)
                .frame(maxWidth: .infinity)
                .shadow(color: .black.opacity(0.45), radius: 18, y: 8)
                .padding(.top, 28)

            VStack(spacing: 8) {
                WhoIsGoingControl(isGroup: Binding(
                    get: { pass.isGroup },
                    set: { group in appState.replaceScheduled(group ? pass.asGroup() : pass.asSolo()) }
                ), onDark: true)
                .accessibilityLabel("Who's going")
                if pass.isGroup {
                    Button { openCrewEditor(startAfter: false) } label: {
                        infoRow("Crew · tap to invite", pass.crewDetail ?? "No one yet · share your invite link", showsChevron: true)
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Shows your invite link and who's on the trek")
                } else {
                    infoRow("Crew", "Just you")
                }
                infoRow("Offline map", "Downloaded · 42 MB")
                infoRow("Last light", "18:04 · start back by 15:30")
                infoRow("Weather", "Check the forecast before you leave")
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)

            Spacer(minLength: 16)

            HStack(spacing: 13) {
                JourneyCapsuleButton(title: "Directions", width: 170, height: 48, fill: JourneyStyle.glass,
                                     font: AppFont.system(size: 16, weight: .semibold), action: onDirections)
                JourneyCapsuleButton(title: "Edit plan", width: 170, height: 48, fill: JourneyStyle.glass,
                                     font: AppFont.system(size: 16, weight: .semibold)) { editing = true }
            }
            .frame(maxWidth: .infinity)

            JourneyCapsuleButton(title: isResumable(pass) ? "Resume trek" : "Start trek", height: 54,
                                 font: AppFont.system(size: 16, weight: .semibold)) { startTapped(pass) }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 8)
        }
        .sheet(isPresented: $editing) {
            ScheduleSheet(trek: pass.trek,
                          initialRoute: pass.trek.routes.firstIndex(of: pass.route) ?? 0,
                          initialDate: pass.date,
                          initialTime: pass.startTime,
                          initialGroup: pass.isGroup,
                          initialCrew: pass.groupCrewNames,
                          planID: pass.id) { edited in
                // Keeps the pass's own crew line ("· all accepted") when the crew didn't change.
                let updated = TrekPlan(
                    id: pass.id, trek: edited.trek, route: edited.route, date: edited.date,
                    startTime: edited.startTime, meetPoint: edited.meetPoint, crewLabel: pass.crewLabel,
                    serial: pass.serial, crewDetail: pass.crewDetail, rememberedCrew: pass.rememberedCrew,
                    rememberedCrewDetail: pass.rememberedCrewDetail
                )
                appState.replaceScheduled(updated.withCrew(edited.isGroup ? edited.crewNames : [], group: edited.isGroup))
                editing = false
            }
        }
        .sheet(isPresented: $editingCrew, onDismiss: crewEditorClosed) {
            CrewEditorSheet(names: pass.groupCrewNames, invite: TrekInvite(plan: pass, host: profile.name)) { names in
                crewEditSaved = true
                appState.replaceScheduled(pass.withCrew(names, group: true))
            }
        }
        .confirmationDialog("Who's going on this trek?", isPresented: $askWhoIsGoing, titleVisibility: .visible) {
            Button("Just me") {
                appState.replaceScheduled(pass.asSolo())
                afterWhoIsGoing = .start
            }
            Button(pass.groupCrewNames.isEmpty ? "Group trek" : "Group trek · You + \(pass.groupCrewNames.count)") {
                appState.replaceScheduled(pass.asGroup())
                afterWhoIsGoing = .start
            }
            Button("Edit crew…") { afterWhoIsGoing = .editCrew }
            Button("Cancel", role: .cancel) { afterWhoIsGoing = nil }
        } message: {
            Text(!pass.isGroup ? "Planned as a Just me trek."
                 : pass.crewNames.isEmpty ? "Planned as a group trek. No one has joined from your invite link yet."
                 : "Planned as a group trek: \(pass.crewNames.joined(separator: ", ")).")
        }
        .onChange(of: askWhoIsGoing) { _, shown in
            guard !shown, let next = afterWhoIsGoing else { return }
            afterWhoIsGoing = nil
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(350))
                switch next {
                case .start: startTrek()
                case .editCrew: openCrewEditor(startAfter: true)
                }
            }
        }
        .fullScreenCover(item: $trekRun) { run in
            TrekFlowView(run: run) { exit in leave(run, exit) }
        }
    }

    // Start trek: a trek already under way resumes at once; a new one first asks who's going.
    private func startTapped(_ pass: TrekPlan) {
        if isResumable(pass) {
            trekRun = appState.run(for: pass)
        } else {
            askWhoIsGoing = true
        }
    }

    // Opens the trek flow with the pass as it is now (after any crew change).
    private func startTrek() {
        guard let pass else { return }
        trekRun = appState.run(for: pass)
    }

    private func openCrewEditor(startAfter: Bool) {
        crewEditSaved = false
        startAfterCrewEdit = startAfter
        editingCrew = true
    }

    // From Start trek › Edit crew…: Done starts the trek, Cancel doesn't.
    private func crewEditorClosed() {
        let start = startAfterCrewEdit && crewEditSaved
        startAfterCrewEdit = false
        crewEditSaved = false
        if start {
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(350))
                startTrek()
            }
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

    // The drawn pass (live text in the WYLD typeface; the Figma pictures aren't used).
    @ViewBuilder private func passArt(_ pass: TrekPlan) -> some View {
        TrekTicketView(scheduled: pass).frame(width: 359)
    }

    // A label with its value.
    private func infoRow(_ label: String, _ value: String, showsChevron: Bool = false) -> some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(AppFont.system(size: 12)).foregroundStyle(JourneyStyle.text.opacity(0.6))
                Text(value).font(AppFont.system(size: 14, weight: .semibold)).foregroundStyle(JourneyStyle.text).lineLimit(1)
            }
            if showsChevron {
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(AppFont.system(size: 12, weight: .semibold))
                    .foregroundStyle(JourneyStyle.text.opacity(0.6))
            }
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

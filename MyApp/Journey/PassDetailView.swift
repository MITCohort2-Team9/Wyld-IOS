import SwiftUI

/// Pass detail (Figma PS/01), pushed from the front Scheduled card.
/// ‹ pops · Directions pushes · Edit plan opens the schedule sheet · Start trek opens the trek flow.
struct PassDetailView: View {
    let passID: UUID
    let onDirections: () -> Void

    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    @State private var editing = false
    /// The trek flow (TREKFLOW_HANDOFF §A) is presented while this is set.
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

    private func content(_ pass: TrekPlan) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: 12) {
                JourneyCircleButton(systemImage: "chevron.left", size: 40, fill: .white.opacity(0.16), label: "Back") { dismiss() }
                Text(pass.trek.name)
                    .font(.playfair(30))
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

    private func isResumable(_ pass: TrekPlan) -> Bool {
        appState.activeRun?.pass.id == pass.id && appState.activeRun?.hasStarted == true
    }

    /// Every exit lands on a tab root: the cover is dismissed first, then the app moves on.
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

    @ViewBuilder private func passArt(_ pass: TrekPlan) -> some View {
        if let image = pass.detailImage {
            Image(image).resizable().accessibilityLabel("\(pass.trek.name) boarding pass")
        } else {
            BoardingPassView(scheduled: pass).frame(width: 359)
        }
    }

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

    /// "Today · meet 06:30 at Malavli station"
    private func subtitle(_ pass: TrekPlan) -> String {
        let cal = Calendar.current
        let day = cal.isDateInToday(pass.date) ? "Today"
            : cal.isDateInTomorrow(pass.date) ? "Tomorrow"
            : pass.date.journeyDay
        return "\(day) · meet \(Self.twentyFourHour(pass.startTime)) at \(pass.meetPoint)"
    }

    static func twentyFourHour(_ time: String) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "h:mm a"
        guard let d = f.date(from: time) else { return time }
        f.dateFormat = "HH:mm"
        return f.string(from: d)
    }
}

// MARK: - Directions (DI/5.1)

struct DirectionsView: View {
    let passID: UUID

    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    private var pass: TrekPlan? { appState.scheduled.first { $0.id == passID } }

    var body: some View {
        ZStack(alignment: .topLeading) {
            JourneyMapBackground(image: "Journey/map-directions-visapur")

            JourneyCircleButton(systemImage: "chevron.left", size: 44, fill: .white.opacity(0.72),
                                tint: JourneyStyle.mapText, label: "Back") { dismiss() }
                .padding(.leading, 16)
                .padding(.top, JourneyStyle.y(58))

            VStack(spacing: 10) {
                MapControlsColumn()
                Image(systemName: "camera")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(JourneyStyle.mapText)
                    .frame(width: 52, height: 52)
                    .background(.white.opacity(0.9), in: Circle())
                    .shadow(color: .black.opacity(0.12), radius: 8, y: 3)
                    .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
            .padding(.trailing, 16)
            .padding(.top, JourneyStyle.y(120))

            VStack { Spacer(); sheet }
        }
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .swipeBackEnabled()
    }

    private var destinationName: String {
        guard let pass else { return "" }
        return pass.trek.id == "visapur-fort" ? "Bhaje village trailhead, Malavli" : "\(pass.meetPoint) (sample)"
    }

    private var sheet: some View {
        VStack(alignment: .leading, spacing: 0) {
            Capsule().fill(Color.black.opacity(0.18)).frame(width: 36, height: 5)
                .frame(maxWidth: .infinity)
                .padding(.top, 8)
            Text("Getting to the trailhead")
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(JourneyStyle.mapText)
                .padding(.top, 18)

            VStack(spacing: 0) {
                place(symbol: "location", kicker: "From · current location", name: "MIT World Peace University, Kothrud")
                Divider().padding(.leading, 16)
                place(symbol: "mappin.and.ellipse", kicker: "To · trailhead", name: destinationName)
            }
            .frame(height: 130)
            .background(.white, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Color.black.opacity(0.08)))
            .padding(.top, 14)

            Text("About 1 h 30 min by car · 52 km (estimate)")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(JourneyStyle.mapText)
                .padding(.top, 16)

            Label("Forest entry fee at the base. Rules can change — confirm locally before you go.",
                  systemImage: "exclamationmark.triangle")
                .font(.system(size: 13))
                .foregroundStyle(Color(hex: 0x8A5A12))
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(JourneyStyle.warning, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .padding(.top, 12)

            JourneyCapsuleButton(title: "Open directions", systemImage: "arrow.triangle.turn.up.right.diamond",
                                 height: 56, font: .system(size: 17, weight: .semibold), action: openDirections)
                .padding(.top, 14)
                .padding(.bottom, 8)
        }
        .padding(.horizontal, 20)
        .background(
            JourneyStyle.sheet
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: 24, topTrailingRadius: 24, style: .continuous))
                .ignoresSafeArea(edges: .bottom)
        )
    }

    private func place(symbol: String, kicker: String, name: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol).font(.system(size: 14)).foregroundStyle(JourneyStyle.mapBody).frame(width: 20)
            VStack(alignment: .leading, spacing: 2) {
                Text(kicker).font(.system(size: 12)).foregroundStyle(JourneyStyle.mapBody)
                Text(name).font(.system(size: 16)).foregroundStyle(JourneyStyle.mapText).lineLimit(1).minimumScaleFactor(0.85)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .frame(maxHeight: .infinity)
        .accessibilityElement(children: .combine)
    }

    /// Apple Maps to the trailhead (sample: approximate coordinates for Bhaje village).
    private func openDirections() {
        let query: String
        if pass?.trek.id == "visapur-fort" {
            query = "daddr=18.7215,73.4865"
        } else {
            let name = pass?.meetPoint ?? ""
            query = "daddr=" + (name.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")
        }
        if let url = URL(string: "maps://?\(query)") { openURL(url) }
    }
}

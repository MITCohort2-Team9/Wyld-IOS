import SwiftUI

enum ActiveTrekRoute: Hashable {
    case planned(UUID)
    case trailMap(trailID: String, scheduledID: UUID?)
}

/// MJ/10 · Scheduled — start, reschedule, remove (overdue stays).
/// Entry point for the Active Trek module.
struct AdventuresView: View {
    @Environment(AppEnvironment.self) private var env
    @Binding var path: [ActiveTrekRoute]

    enum Tab: String, CaseIterable, Identifiable {
        case scheduled = "Scheduled", completed = "Completed", saved = "Saved"
        var id: String { rawValue }
    }

    @State private var tab: Tab = .scheduled
    @State private var rescheduling: ScheduledTrek?
    @State private var removing: ScheduledTrek?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Adventures")
                    .font(WyldFont.displayL)
                    .foregroundStyle(WyldColor.textPrimary)
                    .padding(.top, 8)

                if let inProgress = env.trekInProgress, let trail = env.trails.trail(id: inProgress.trailID) {
                    InProgressCard(trail: trail, session: inProgress) {
                        path.append(.trailMap(trailID: trail.id, scheduledID: inProgress.scheduledTrekID))
                    }
                }

                SegmentedTabs(selection: $tab)

                switch tab {
                case .scheduled: scheduledList
                case .completed: completedList
                case .saved: emptyState("Nothing saved yet", "Trails you save from Discover will appear here.")
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
        }
        .background(WyldColor.bgBase.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .sheet(item: $rescheduling) { trek in
            RescheduleSheet(trek: trek) { date in env.store.reschedule(id: trek.id, to: date) }
                .presentationDetents([.medium, .large])
                .presentationBackground(WyldColor.bgSurface)
        }
        .confirmationDialog("Remove this trek?", isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } }),
                            titleVisibility: .visible, presenting: removing) { trek in
            Button("Remove", role: .destructive) { withAnimation { env.store.removeScheduled(id: trek.id) } }
        } message: { _ in
            Text("It will be removed from your scheduled adventures.")
        }
    }

    @ViewBuilder
    private var scheduledList: some View {
        let treks = env.store.scheduled.sorted { $0.date < $1.date }
        if treks.isEmpty {
            emptyState("Nothing scheduled", "Schedule a trek from Discover and it will wait here for trek day.")
        } else {
            ForEach(treks) { trek in
                if let trail = env.trails.trail(id: trek.trailID) {
                    ScheduledTrekCard(
                        trek: trek, trail: trail,
                        onOpen: { path.append(.planned(trek.id)) },
                        onStart: { path.append(.trailMap(trailID: trail.id, scheduledID: trek.id)) },
                        onReschedule: { rescheduling = trek },
                        onRemove: { removing = trek }
                    )
                }
            }
        }
    }

    @ViewBuilder
    private var completedList: some View {
        let sessions = env.store.finishedSessions
        if sessions.isEmpty {
            emptyState("No treks yet", "Treks you finish — fully or partially — are kept here.")
        } else {
            ForEach(sessions) { session in
                if let trail = env.trails.trail(id: session.trailID) {
                    CompletedTrekRow(trail: trail, session: session)
                }
            }
        }
    }

    private func emptyState(_ title: String, _ message: String) -> some View {
        VStack(spacing: 6) {
            Text(title).font(NewspaperFont.font(.headline)).foregroundStyle(WyldColor.textPrimary)
            Text(message).font(NewspaperFont.font(.subheadline)).foregroundStyle(WyldColor.textSecondary).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }
}

struct SegmentedTabs: View {
    @Binding var selection: AdventuresView.Tab
    @Namespace private var namespace

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AdventuresView.Tab.allCases) { tab in
                Button {
                    withAnimation(.snappy) { selection = tab }
                } label: {
                    Text(tab.rawValue)
                        .font(NewspaperFont.font(.subheadline).weight(selection == tab ? .semibold : .regular))
                        .foregroundStyle(selection == tab ? WyldColor.textPrimary : WyldColor.textSecondary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 34)
                        .background {
                            if selection == tab {
                                RoundedRectangle(cornerRadius: 9).fill(WyldColor.bgRaised)
                                    .shadow(color: .black.opacity(0.08), radius: 2, y: 1)
                                    .matchedGeometryEffect(id: "tab", in: namespace)
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selection == tab ? .isSelected : [])
            }
        }
        .padding(3)
        .background(Color(hex: 0xE6E0D4), in: RoundedRectangle(cornerRadius: 12))
    }
}

private struct ScheduledTrekCard: View {
    let trek: ScheduledTrek
    let trail: Trail
    let onOpen: () -> Void
    let onStart: () -> Void
    let onReschedule: () -> Void
    let onRemove: () -> Void

    var body: some View {
        let overdue = trek.isOverdue()
        VStack(alignment: .leading, spacing: 12) {
            Button(action: onOpen) {
                HStack(alignment: .top, spacing: 12) {
                    Image(trail.heroImageName ?? "discovery_cloud_line")
                        .resizable().scaledToFill()
                        .frame(width: 52, height: 52)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(trail.destination).font(NewspaperFont.font(.headline)).foregroundStyle(WyldColor.textPrimary)
                        Text(dateLine(overdue: overdue))
                            .font(NewspaperFont.font(.subheadline))
                            .foregroundStyle(overdue ? WyldColor.statusWarning : WyldColor.textSecondary)
                        if overdue {
                            Text("Still scheduled — start, reschedule or remove")
                                .font(NewspaperFont.font(.caption)).foregroundStyle(WyldColor.textSecondary)
                        }
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            HStack(spacing: 8) {
                PillButton(title: "Start", kind: .primary, height: 36, action: onStart)
                PillButton(title: "Reschedule", kind: .neutral, height: 36, action: onReschedule)
                PillButton(title: "Remove", kind: .dangerSoft, height: 36, action: onRemove)
            }
        }
        .padding(12)
        .background(WyldColor.bgRaised, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16)
            .strokeBorder(WyldColor.lineSeparator, lineWidth: 1))
    }

    private func dateLine(overdue: Bool) -> String {
        let day = trek.date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
        if overdue { return "Was \(day) · overdue" }
        var line = Calendar.current.isDateInToday(trek.date) ? "Today, \(trek.date.formatted(date: .omitted, time: .shortened))"
            : "\(day), \(trek.date.formatted(date: .omitted, time: .shortened))"
        if let crew = trek.crewName { line += " · with \(crew)" }
        return line
    }
}

private struct InProgressCard: View {
    let trail: Trail
    let session: TrekSession
    let onResume: () -> Void

    var body: some View {
        Button(action: onResume) {
            HStack(spacing: 12) {
                Image(systemName: session.status == .active ? "figure.hiking" : "pause.fill")
                    .font(NewspaperFont.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(WyldColor.routeMain, in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text(session.status == .active ? "Trek in progress" : "Trek paused").stampStyle(WyldColor.routeMain)
                    Text(trail.name).font(NewspaperFont.font(.headline)).foregroundStyle(WyldColor.textPrimary)
                    Text("\(Int((session.progressFraction * 100).rounded()))% · \(WyldFormat.distance(session.distanceMeters)) walked")
                        .font(NewspaperFont.font(.footnote)).foregroundStyle(WyldColor.textSecondary)
                }
                Spacer()
                Text("Open").font(NewspaperFont.font(.subheadline).weight(.semibold)).foregroundStyle(WyldColor.actionPrimaryText)
            }
            .padding(12)
            .background(WyldColor.statusSuccessSoft, in: RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }
}

private struct CompletedTrekRow: View {
    let trail: Trail
    let session: TrekSession

    var body: some View {
        HStack(spacing: 12) {
            Image(trail.heroImageName ?? "discovery_cloud_line")
                .resizable().scaledToFill()
                .frame(width: 52, height: 52)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            VStack(alignment: .leading, spacing: 2) {
                Text(trail.name).font(NewspaperFont.font(.headline)).foregroundStyle(WyldColor.textPrimary)
                Text("\((session.endedAt ?? session.startedAt).formatted(date: .abbreviated, time: .omitted)) · \(WyldFormat.distance(session.distanceMeters)) · \(WyldFormat.duration(session.accumulatedActiveSeconds))")
                    .font(NewspaperFont.font(.footnote)).foregroundStyle(WyldColor.textSecondary)
            }
            Spacer()
            StampTag(text: session.status == .partial ? "Partial \(Int((session.progressFraction * 100).rounded()))%" : "Complete",
                     foreground: session.status == .partial ? WyldColor.statusWarning : WyldColor.statusSuccess,
                     background: session.status == .partial ? WyldColor.statusWarningSoft : WyldColor.statusSuccessSoft)
        }
        .padding(12)
        .background(WyldColor.bgRaised, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(WyldColor.lineSeparator, lineWidth: 1))
    }
}

struct RescheduleSheet: View {
    let trek: ScheduledTrek
    let onSave: (Date) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var date: Date

    init(trek: ScheduledTrek, onSave: @escaping (Date) -> Void) {
        self.trek = trek
        self.onSave = onSave
        _date = State(initialValue: max(trek.date, .now))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Reschedule").font(WyldFont.titleS).foregroundStyle(WyldColor.textPrimary)
            DatePicker("Day and start time", selection: $date, in: Date.now..., displayedComponents: [.date, .hourAndMinute])
                .datePickerStyle(.graphical)
                .tint(WyldColor.actionPrimary)
            PrimaryLedgeButton(title: "Save") {
                onSave(date)
                dismiss()
            }
        }
        .padding(20)
    }
}

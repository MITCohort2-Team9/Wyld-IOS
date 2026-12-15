import SwiftUI

// The "Schedule <trek>" sheet (Figma SW/01): route, calendar, start time, who's going,
// meet point / crew / reminder, and a fixed "SCHEDULE & GET TREK TICKET" button.
struct ScheduleSheet: View {
    let trek: Trek
    let onConfirm: (TrekPlan) -> Void

    @Environment(AppState.self) private var appState
    @Environment(UserProfile.self) private var profile
    // The sheet's choices live in the view model.
    @State private var model: ScheduleViewModel

    // The initial values prefill the sheet when editing an existing plan (My Journey › Edit plan).
    init(trek: Trek, initialRoute: Int, initialDate: Date? = nil, initialTime: String? = nil, initialGroup: Bool? = nil,
         initialCrew: [String]? = nil, planID: UUID? = nil, onConfirm: @escaping (TrekPlan) -> Void) {
        self.trek = trek
        self.onConfirm = onConfirm
        _model = State(initialValue: ScheduleViewModel(trek: trek, initialRoute: initialRoute, initialDate: initialDate,
                                                       initialTime: initialTime, initialGroup: initialGroup,
                                                       initialCrew: initialCrew, planID: planID))
    }

    @State private var editingCrew = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Schedule \(trek.name)")
                        .font(WyldType.display(TabHeader.titleSize - 6, relativeTo: .title))
                        .foregroundStyle(Color.wyld.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    routeSubtitle
                }
                .padding(.top, 36)

                section("Date") { MonthCalendar(selection: $model.date) }

                section("Start time") {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 8) {
                            ForEach(model.times, id: \.self) { t in
                                TimeChip(title: t, isSelected: model.time == t) {
                                    withAnimation(.snappy) { model.time = t }
                                }
                            }
                        }
                        if model.time == "Custom" {
                            DatePicker("Custom start", selection: $model.customTime, displayedComponents: .hourAndMinute)
                                .font(AppFont.system(size: 14))
                                .transition(.opacity.combined(with: .move(edge: .top)))
                        }
                        Text(trek.startTip).font(AppFont.system(size: 12)).foregroundStyle(Color.wyld.textSecondary)
                    }
                }

                section("Who's going") { WhoIsGoingControl(isGroup: $model.isGroup) }

                VStack(spacing: 0) {
                    row("Meet point", value: trek.meetPoint)
                    Divider().padding(.leading, 16)
                    if model.isGroup {
                        Button { editingCrew = true } label: { rowLabel("Crew", value: model.crewSummary) }
                            .buttonStyle(.plain)
                            .accessibilityHint("Shows your invite link")
                    } else {
                        row("Crew", value: "Just you")
                    }
                    Divider().padding(.leading, 16)
                    Menu {
                        ForEach(["Evening before", "Morning of", "None"], id: \.self) { option in
                            Button(option) { model.reminder = option }
                        }
                    } label: {
                        rowLabel("Reminder", value: model.reminder)
                    }
                }
                .background(Color.wyld.surfaceMuted, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
        .safeAreaInset(edge: .bottom) {
            PrimaryCapsuleButton(title: "SCHEDULE & GET TREK TICKET", action: confirm)
                .padding(.horizontal, 20)
                .padding(.top, 10)
                .background(Color.wyld.background)
        }
        .background(Color.wyld.background)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(28)
        .sheet(isPresented: $editingCrew) {
            CrewEditorSheet(names: TrekPlan.cleanCrew(model.crewNames),
                            invite: model.invite(host: profile.name, serial: appState.nextSerial())) { names in
                model.crewNames = names
            }
        }
    }

    // Subtitle under the heading: the route picked on the trail page, with "Change".
    private var routeSubtitle: some View {
        HStack(spacing: 8) {
            Capsule().fill(Color.wyld.forest).frame(width: 18, height: 4)
            Text("\(trek.routes[model.route]) route")
                .font(AppFont.system(size: 16, weight: .medium))
                .foregroundStyle(Color.wyld.textSecondary)
                .contentTransition(.opacity)
            Spacer(minLength: 8)
            if trek.routes.count > 1 {
                Menu {
                    Picker("Route", selection: $model.route) {
                        ForEach(Array(trek.routes.enumerated()), id: \.offset) { i, name in
                            Text(name).tag(i)
                        }
                    }
                } label: {
                    Text("Change")
                        .font(AppFont.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color.wyld.forestMid)
                        .frame(minHeight: 44)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }

    // A small grey title above a block of controls.
    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(AppFont.system(size: 13, weight: .semibold)).foregroundStyle(Color.wyld.textSecondary)
            content()
        }
    }

    // A row that only shows a value.
    private func row(_ title: String, value: String) -> some View {
        rowLabel(title, value: value)
    }

    // One row in the meet point / crew / reminder card.
    private func rowLabel(_ title: String, value: String) -> some View {
        HStack {
            Text(title).font(AppFont.system(size: 15, weight: .semibold)).foregroundStyle(Color.wyld.textPrimary)
            Spacer()
            Text(value).font(AppFont.system(size: 15)).foregroundStyle(Color.wyld.textSecondary)
            Image(systemName: "chevron.right").font(AppFont.system(size: 12, weight: .semibold)).foregroundStyle(Color.wyld.textSecondary)
        }
        .padding(.horizontal, 16).frame(height: 52)
        .contentShape(Rectangle())
    }

    // Hands the finished plan back to the screen that opened the sheet.
    private func confirm() {
        onConfirm(model.makePlan(serial: appState.nextSerial()))
    }
}

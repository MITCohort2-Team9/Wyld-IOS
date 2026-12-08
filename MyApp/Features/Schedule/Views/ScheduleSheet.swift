import SwiftUI

// The "Schedule <trek>" sheet (Figma SW/01): route, calendar, start time, who's going,
// meet point / crew / reminder, and a fixed "SCHEDULE & GET BOARDING PASS" button.
struct ScheduleSheet: View {
    let trek: Trek
    let onConfirm: (TrekPlan) -> Void

    @Environment(AppState.self) private var appState
    // The sheet's choices live in the view model.
    @State private var model: ScheduleViewModel

    // The initial values prefill the sheet when editing an existing plan (My Journey › Edit plan).
    init(trek: Trek, initialRoute: Int, initialDate: Date? = nil, initialTime: String? = nil, initialGroup: Bool? = nil,
         onConfirm: @escaping (TrekPlan) -> Void) {
        self.trek = trek
        self.onConfirm = onConfirm
        _model = State(initialValue: ScheduleViewModel(trek: trek, initialRoute: initialRoute, initialDate: initialDate,
                                                       initialTime: initialTime, initialGroup: initialGroup))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                Text("Schedule \(trek.name)")
                    .font(WyldType.display(28, relativeTo: .title))
                    .foregroundStyle(Color.wyld.textPrimary)
                    .padding(.top, 8)

                routeRow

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
                                .font(NewspaperFont.system(size: 14))
                                .transition(.opacity.combined(with: .move(edge: .top)))
                        }
                        Text(trek.startTip).font(NewspaperFont.system(size: 12)).foregroundStyle(Color.wyld.textSecondary)
                    }
                }

                section("Who's going") { WhoIsGoingControl(isGroup: $model.isGroup) }

                VStack(spacing: 0) {
                    row("Meet point", value: trek.meetPoint)
                    Divider().padding(.leading, 16)
                    row("Crew", value: model.isGroup ? "You + 3 invited" : "Just you")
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
            PrimaryCapsuleButton(title: "SCHEDULE & GET BOARDING PASS", action: confirm)
                .padding(.horizontal, 20)
                .padding(.top, 10)
                .background(Color.wyld.background)
        }
        .background(Color.wyld.background)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(28)
    }

    // The chosen route with a "Change" menu.
    private var routeRow: some View {
        HStack(spacing: 10) {
            Capsule().fill(Color.wyld.forest).frame(width: 18, height: 4)
            Text("\(trek.routes[model.route]) route")
                .font(NewspaperFont.system(size: 14, weight: .medium))
                .foregroundStyle(Color.wyld.textPrimary)
            Spacer()
            Menu {
                ForEach(Array(trek.routes.enumerated()), id: \.offset) { i, name in
                    Button(name) { model.route = i }
                }
            } label: {
                Text("Change").font(NewspaperFont.system(size: 14, weight: .semibold)).foregroundStyle(Color.wyld.forestMid)
            }
        }
        .padding(.horizontal, 14).frame(height: 44)
        .background(Color.wyld.surfaceMuted, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    // A small grey title above a block of controls.
    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(NewspaperFont.system(size: 13, weight: .semibold)).foregroundStyle(Color.wyld.textSecondary)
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
            Text(title).font(NewspaperFont.system(size: 15, weight: .semibold)).foregroundStyle(Color.wyld.textPrimary)
            Spacer()
            Text(value).font(NewspaperFont.system(size: 15)).foregroundStyle(Color.wyld.textSecondary)
            Image(systemName: "chevron.right").font(NewspaperFont.system(size: 12, weight: .semibold)).foregroundStyle(Color.wyld.textSecondary)
        }
        .padding(.horizontal, 16).frame(height: 52)
        .contentShape(Rectangle())
    }

    // Hands the finished plan back to the screen that opened the sheet.
    private func confirm() {
        onConfirm(model.makePlan(serial: appState.nextSerial()))
    }
}

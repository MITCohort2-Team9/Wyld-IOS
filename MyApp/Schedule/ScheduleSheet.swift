import SwiftUI

/// "Schedule <trek>" sheet (Figma SW/01 · recording 0:23–0:26).
/// Route row with Change · inline Monday-first calendar · start time chips · who's going ·
/// meet point / crew / reminder rows · fixed "SCHEDULE & GET BOARDING PASS".
struct ScheduleSheet: View {
    let trek: Trek
    let onConfirm: (ScheduledTrek) -> Void

    @Environment(AppState.self) private var appState
    @State private var route: Int
    @State private var date: Date = ScheduleSheet.nextSunday()
    @State private var time = "6:30 AM"
    @State private var customTime = Calendar.current.date(bySettingHour: 6, minute: 0, second: 0, of: .now) ?? .now
    @State private var isGroup = false
    @State private var reminder = "Evening before"

    private let times = ["5:30 AM", "6:30 AM", "7:30 AM", "Custom"]

    /// `initialDate` / `initialTime` prefill the sheet when editing an existing plan (My Journey › Edit plan).
    init(trek: Trek, initialRoute: Int, initialDate: Date? = nil, initialTime: String? = nil, initialGroup: Bool? = nil,
         onConfirm: @escaping (ScheduledTrek) -> Void) {
        self.trek = trek
        self.onConfirm = onConfirm
        _route = State(initialValue: min(max(initialRoute, 0), trek.routes.count - 1))
        if let initialGroup { _isGroup = State(initialValue: initialGroup) }
        if let initialDate { _date = State(initialValue: Calendar.current.startOfDay(for: initialDate)) }
        if let initialTime {
            if ["5:30 AM", "6:30 AM", "7:30 AM"].contains(initialTime) {
                _time = State(initialValue: initialTime)
            } else {
                let f = DateFormatter()
                f.locale = Locale(identifier: "en_US_POSIX")
                f.dateFormat = "h:mm a"
                _time = State(initialValue: "Custom")
                if let d = f.date(from: initialTime),
                   let custom = Calendar.current.date(bySettingHour: Calendar.current.component(.hour, from: d),
                                                      minute: Calendar.current.component(.minute, from: d), second: 0, of: .now) {
                    _customTime = State(initialValue: custom)
                }
            }
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                Text("Schedule \(trek.name)")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(Color.wyld.textPrimary)
                    .padding(.top, 8)

                routeRow

                section("Date") { MonthCalendar(selection: $date) }

                section("Start time") {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 8) {
                            ForEach(times, id: \.self) { t in
                                TimeChip(title: t, isSelected: time == t) {
                                    withAnimation(.snappy) { time = t }
                                }
                            }
                        }
                        if time == "Custom" {
                            DatePicker("Custom start", selection: $customTime, displayedComponents: .hourAndMinute)
                                .font(.system(size: 14))
                                .transition(.opacity.combined(with: .move(edge: .top)))
                        }
                        Text(trek.startTip).font(.system(size: 12)).foregroundStyle(Color.wyld.textSecondary)
                    }
                }

                section("Who's going") { WhoIsGoingControl(isGroup: $isGroup) }

                VStack(spacing: 0) {
                    row("Meet point", value: trek.meetPoint)
                    Divider().padding(.leading, 16)
                    row("Crew", value: isGroup ? "You + 3 invited" : "Just you")
                    Divider().padding(.leading, 16)
                    Menu {
                        ForEach(["Evening before", "Morning of", "None"], id: \.self) { option in
                            Button(option) { reminder = option }
                        }
                    } label: {
                        rowLabel("Reminder", value: reminder)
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

    // MARK: Pieces

    private var routeRow: some View {
        HStack(spacing: 10) {
            Capsule().fill(Color.wyld.forest).frame(width: 18, height: 4)
            Text("\(trek.routes[route]) route")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Color.wyld.textPrimary)
            Spacer()
            Menu {
                ForEach(Array(trek.routes.enumerated()), id: \.offset) { i, name in
                    Button(name) { route = i }
                }
            } label: {
                Text("Change").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.wyld.forestMid)
            }
        }
        .padding(.horizontal, 14).frame(height: 44)
        .background(Color.wyld.surfaceMuted, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.system(size: 13, weight: .semibold)).foregroundStyle(Color.wyld.textSecondary)
            content()
        }
    }

    private func row(_ title: String, value: String) -> some View {
        rowLabel(title, value: value)
    }

    private func rowLabel(_ title: String, value: String) -> some View {
        HStack {
            Text(title).font(.system(size: 15, weight: .semibold)).foregroundStyle(Color.wyld.textPrimary)
            Spacer()
            Text(value).font(.system(size: 15)).foregroundStyle(Color.wyld.textSecondary)
            Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold)).foregroundStyle(Color.wyld.textSecondary)
        }
        .padding(.horizontal, 16).frame(height: 52)
        .contentShape(Rectangle())
    }

    // MARK: Actions

    private func confirm() {
        let startLabel: String
        if time == "Custom" {
            startLabel = customTime.formatted(date: .omitted, time: .shortened)
        } else {
            startLabel = time
        }
        onConfirm(ScheduledTrek(
            trek: trek,
            route: trek.routes[route],
            date: date,
            startTime: startLabel,
            meetPoint: trek.meetPoint,
            crewLabel: isGroup ? "You + 3" : "Just you",
            serial: appState.nextSerial()
        ))
    }

    /// Default selection: the next Sunday after today.
    static func nextSunday() -> Date {
        let cal = Calendar.current
        let today = cal.startOfDay(for: .now)
        return cal.nextDate(after: today, matching: DateComponents(weekday: 1), matchingPolicy: .nextTime) ?? today
    }
}

// MARK: - Controls

struct TimeChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Color.wyld.textPrimary)
                .padding(.horizontal, 12).frame(height: 36)
                .background {
                    Capsule().fill(isSelected ? Color.wyld.forestTint : .clear)
                    Capsule().stroke(isSelected ? Color.wyld.forest : Color.wyld.separator, lineWidth: isSelected ? 1.5 : 1)
                }
                .contentShape(Capsule())
        }
        .buttonStyle(PressScaleStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// Two-option segmented control with a sliding white thumb ("Just me" / "Group trek").
struct WhoIsGoingControl: View {
    @Binding var isGroup: Bool
    @Namespace private var thumb

    var body: some View {
        HStack(spacing: 0) {
            option("Just me", selected: !isGroup) { isGroup = false }
            option("Group trek", selected: isGroup) { isGroup = true }
        }
        .padding(3)
        .background(Color.wyld.surfaceMuted, in: Capsule())
        .sensoryFeedback(.selection, trigger: isGroup)
    }

    private func option(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(.spring(duration: 0.3, bounce: 0.15)) { action() }
        } label: {
            Text(title)
                .font(.system(size: 14, weight: selected ? .semibold : .regular))
                .foregroundStyle(selected ? Color.wyld.textPrimary : Color.wyld.textSecondary)
                .frame(maxWidth: .infinity).frame(height: 36)
                .background {
                    if selected {
                        Capsule().fill(.white)
                            .shadow(color: .black.opacity(0.08), radius: 4, y: 1)
                            .matchedGeometryEffect(id: "thumb", in: thumb)
                    }
                }
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// Monday-first month grid (Figma SW/01). Past days are disabled; the selected day is a filled forest circle.
struct MonthCalendar: View {
    @Binding var selection: Date
    @State private var month: Date

    private let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.firstWeekday = 2
        return c
    }()

    init(selection: Binding<Date>) {
        _selection = selection
        var c = Calendar(identifier: .gregorian)
        c.firstWeekday = 2
        let start = c.date(from: c.dateComponents([.year, .month], from: selection.wrappedValue)) ?? .now
        _month = State(initialValue: start)
    }

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                Text(month.formatted(.dateTime.month(.wide).year()))
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color.wyld.textPrimary)
                Spacer()
                Button { shiftMonth(-1) } label: { Image(systemName: "chevron.left") }
                    .disabled(!canGoBack)
                    .accessibilityLabel("Previous month")
                Button { shiftMonth(1) } label: { Image(systemName: "chevron.right") }
                    .padding(.leading, 18)
                    .accessibilityLabel("Next month")
            }
            .font(.system(size: 15, weight: .semibold))
            .tint(Color.wyld.forest)
            .sensoryFeedback(.selection, trigger: selection)

            let columns = Array(repeating: GridItem(.flexible(), spacing: 0), count: 7)
            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(Array(["M", "T", "W", "T", "F", "S", "S"].enumerated()), id: \.offset) { _, d in
                    Text(d).font(.system(size: 12, weight: .medium)).foregroundStyle(Color.wyld.textSecondary)
                }
                ForEach(Array(cells.enumerated()), id: \.offset) { _, day in
                    if let day {
                        dayCell(day)
                    } else {
                        Color.clear.frame(height: 38)
                    }
                }
            }
        }
    }

    private var cells: [Date?] {
        guard let range = calendar.range(of: .day, in: .month, for: month) else { return [] }
        let weekday = calendar.component(.weekday, from: month)
        let lead = (weekday - calendar.firstWeekday + 7) % 7
        let days: [Date?] = range.compactMap { calendar.date(byAdding: .day, value: $0 - 1, to: month) }
        return Array(repeating: nil, count: lead) + days
    }

    private var canGoBack: Bool {
        let thisMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: .now)) ?? .now
        return month > thisMonth
    }

    private func shiftMonth(_ delta: Int) {
        if let next = calendar.date(byAdding: .month, value: delta, to: month) {
            withAnimation(.snappy) { month = next }
        }
    }

    @ViewBuilder
    private func dayCell(_ day: Date) -> some View {
        let isPast = day < calendar.startOfDay(for: .now)
        let isSelected = calendar.isDate(day, inSameDayAs: selection)
        Button {
            withAnimation(.spring(duration: 0.3, bounce: 0.2)) { selection = day }
        } label: {
            Text("\(calendar.component(.day, from: day))")
                .font(.system(size: 16, weight: isSelected ? .bold : .regular))
                .foregroundStyle(isSelected ? Color.white : (isPast ? Color.wyld.textSecondary.opacity(0.45) : Color.wyld.textPrimary))
                .frame(width: 38, height: 38)
                .background { if isSelected { Circle().fill(Color.wyld.forest) } }
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .disabled(isPast)
        .accessibilityLabel(day.formatted(date: .complete, time: .omitted))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

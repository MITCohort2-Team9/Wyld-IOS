import SwiftUI

// Monday-first month grid (Figma SW/01). Past days are disabled; the selected day is a filled forest circle.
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
                    .font(NewspaperFont.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color.wyld.textPrimary)
                Spacer()
                Button { shiftMonth(-1) } label: { Image(systemName: "chevron.left") }
                    .disabled(!canGoBack)
                    .accessibilityLabel("Previous month")
                Button { shiftMonth(1) } label: { Image(systemName: "chevron.right") }
                    .padding(.leading, 18)
                    .accessibilityLabel("Next month")
            }
            .font(NewspaperFont.system(size: 15, weight: .semibold))
            .tint(Color.wyld.forest)
            .sensoryFeedback(.selection, trigger: selection)

            let columns = Array(repeating: GridItem(.flexible(), spacing: 0), count: 7)
            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(Array(["M", "T", "W", "T", "F", "S", "S"].enumerated()), id: \.offset) { _, d in
                    Text(d).font(NewspaperFont.system(size: 12, weight: .medium)).foregroundStyle(Color.wyld.textSecondary)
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

    // Shows the previous or next month.
    private func shiftMonth(_ delta: Int) {
        if let next = calendar.date(byAdding: .month, value: delta, to: month) {
            withAnimation(.snappy) { month = next }
        }
    }

    // One day; past days are greyed out and can't be picked.
    @ViewBuilder
    private func dayCell(_ day: Date) -> some View {
        let isPast = day < calendar.startOfDay(for: .now)
        let isSelected = calendar.isDate(day, inSameDayAs: selection)
        Button {
            withAnimation(.spring(duration: 0.3, bounce: 0.2)) { selection = day }
        } label: {
            Text("\(calendar.component(.day, from: day))")
                .font(NewspaperFont.system(size: 16, weight: isSelected ? .bold : .regular))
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

import SwiftUI
import SwiftData

struct CalendarView: View {
    @Query(filter: #Predicate<Loan> { $0.isClosed == false })
    private var loans: [Loan]

    @State private var month = Date()
    @State private var selected = Date()
    private let cal = Calendar.current

    private func monthStart(_ date: Date) -> Date {
        cal.date(from: cal.dateComponents([.year, .month], from: date)) ?? date
    }

    /// The due date of a loan inside the month of `date` (nil if it is not due yet that month).
    private func dueDate(_ loan: Loan, inMonthOf date: Date) -> Date? {
        let target = monthStart(date)
        guard target >= monthStart(loan.nextDueDate) else { return nil }
        var comps = cal.dateComponents([.year, .month], from: target)
        comps.day = loan.dueDay
        return cal.date(from: comps)
    }

    /// Dues of the shown month, grouped by day number. Calculated once per refresh.
    private var dueMap: [Int: [Loan]] {
        var map: [Int: [Loan]] = [:]
        for loan in loans {
            guard let due = dueDate(loan, inMonthOf: month) else { continue }
            map[cal.component(.day, from: due), default: []].append(loan)
        }
        return map
    }

    private var days: [Date?] {
        let start = monthStart(month)
        let range = cal.range(of: .day, in: .month, for: start) ?? 1..<31
        let weekday = cal.component(.weekday, from: start)
        let lead = (weekday - cal.firstWeekday + 7) % 7
        var result: [Date?] = Array(repeating: nil, count: lead)
        for d in range {
            result.append(cal.date(byAdding: .day, value: d - 1, to: start))
        }
        return result
    }

    private var weekdaySymbols: [String] {
        let symbols = cal.veryShortWeekdaySymbols
        let shift = cal.firstWeekday - 1
        return Array(symbols[shift...] + symbols[..<shift])
    }

    var body: some View {
        let map = dueMap
        let days = self.days
        let selectedItems = map[cal.component(.day, from: selected)] ?? []

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Calendar")
                        .font(.system(size: 34, weight: .light, design: .rounded))
                        .foregroundStyle(Theme.ink)

                    VStack(spacing: 12) {
                        header
                        weekdayRow
                        grid(days: days, map: map)
                    }
                    .cardStyle()
                    .foregroundStyle(Theme.ink)

                    VStack(alignment: .leading, spacing: 10) {
                        Text(selected.formatted(date: .complete, time: .omitted))
                            .font(.headline)
                            .foregroundStyle(Theme.ink)
                        if selectedItems.isEmpty {
                            Text("No payments on this day.")
                                .foregroundStyle(Theme.muted)
                                .cardStyle()
                        } else {
                            ForEach(selectedItems) { loan in
                                LoanRowView(loan: loan)
                                    .cardStyle()
                                    .foregroundStyle(Theme.ink)
                            }
                        }
                    }
                }
                .padding()
            }
            .background(Theme.background)
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private var header: some View {
        HStack {
            Button { changeMonth(-1) } label: {
                Image(systemName: "chevron.left")
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            Spacer()
            Text(month.formatted(.dateTime.month(.wide).year()))
                .font(.headline)
            Spacer()
            Button { changeMonth(1) } label: {
                Image(systemName: "chevron.right")
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
        }
        .foregroundStyle(Theme.brand)
        .overlay {
            Text(month.formatted(.dateTime.month(.wide).year()))
                .font(.headline)
                .foregroundStyle(Theme.ink)
        }
    }

    private var weekdayRow: some View {
        HStack {
            ForEach(Array(weekdaySymbols.enumerated()), id: \.offset) { _, symbol in
                Text(symbol)
                    .font(.caption.bold())
                    .foregroundStyle(Theme.muted)
                    .frame(maxWidth: .infinity)
            }
        }
    }

    private func grid(days: [Date?], map: [Int: [Loan]]) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 8) {
            ForEach(Array(days.enumerated()), id: \.offset) { _, day in
                if let day {
                    dayCell(day, hasDue: map[cal.component(.day, from: day)] != nil)
                } else {
                    Color.clear.frame(height: 40)
                }
            }
        }
    }

    private func dayCell(_ day: Date, hasDue: Bool) -> some View {
        let isSelected = cal.isDate(day, inSameDayAs: selected)
        let isToday = cal.isDateInToday(day)
        return Button {
            selected = day
        } label: {
            VStack(spacing: 3) {
                Text("\(cal.component(.day, from: day))")
                    .font(.subheadline.weight(isToday ? .bold : .regular))
                    .foregroundStyle(isSelected ? Color.white : Theme.ink)
                Circle()
                    .fill(hasDue ? (isSelected ? Color.white : Theme.brand) : Color.clear)
                    .frame(width: 6, height: 6)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 40)
            .background(isSelected ? Theme.brand : Color.clear,
                        in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func changeMonth(_ delta: Int) {
        guard let new = cal.date(byAdding: .month, value: delta, to: month) else { return }
        month = new
        selected = cal.isDate(new, equalTo: Date(), toGranularity: .month) ? Date() : monthStart(new)
    }
}
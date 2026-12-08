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
                VStack(alignment: .leading, spacing: 10) {
                    Text("Calendar")
                        .font(.appSize(26, .light, rounded: true))
                        .foregroundStyle(Theme.ink)

                    VStack(spacing: 6) {
                        header
                        weekdayRow
                        grid(days: days, map: map)
                    }
                    .cardStyle()
                    .foregroundStyle(Theme.ink)

                    VStack(alignment: .leading, spacing: 8) {
                        Text(selected.formatted(date: .complete, time: .omitted))
                            .font(.app(.headline))
                            .foregroundStyle(Theme.ink)
                        if selectedItems.isEmpty {
                            Text("No payments on this day.")
                                .font(.app(.footnote))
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
                .padding(.horizontal, 14)
                .padding(.top, 4)
                .padding(.bottom, 16)
            }
            .background(Theme.background)
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private var header: some View {
        HStack {
            Button { changeMonth(-1) } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.brand)
                    .frame(width: 36, height: 32)
                    .contentShape(Rectangle())
            }
            Spacer()
            Text(month.formatted(.dateTime.month(.wide).year()))
                .font(.app(.headline))
                .foregroundStyle(Theme.ink)
            Spacer()
            Button { changeMonth(1) } label: {
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.brand)
                    .frame(width: 36, height: 32)
                    .contentShape(Rectangle())
            }
        }
    }

    private var weekdayRow: some View {
        HStack {
            ForEach(Array(weekdaySymbols.enumerated()), id: \.offset) { _, symbol in
                Text(symbol)
                    .font(.app(.caption, .bold))
                    .foregroundStyle(Theme.muted)
                    .frame(maxWidth: .infinity)
            }
        }
    }

    private func grid(days: [Date?], map: [Int: [Loan]]) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 3) {
            ForEach(Array(days.enumerated()), id: \.offset) { _, day in
                if let day {
                    dayCell(day, hasDue: map[cal.component(.day, from: day)] != nil)
                } else {
                    Color.clear.frame(height: 32)
                }
            }
        }
    }

    private func dayCell(_ day: Date, hasDue: Bool) -> some View {
        let isSelected = cal.isDate(day, inSameDayAs: selected)
        let isToday = cal.isDateInToday(day)
        let weight: Font.Weight = isToday ? Font.Weight.bold : Font.Weight.regular
        return Button {
            selected = day
        } label: {
            VStack(spacing: 2) {
                Text("\(cal.component(.day, from: day))")
                    .font(.app(.subheadline, weight))
                    .foregroundStyle(isSelected ? Color.white : Theme.ink)
                Circle()
                    .fill(hasDue ? (isSelected ? Color.white : Theme.brand) : Color.clear)
                    .frame(width: 4, height: 4)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 32)
            .background(isSelected ? Theme.brand : Color.clear,
                        in: RoundedRectangle(cornerRadius: 8, style: .continuous))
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
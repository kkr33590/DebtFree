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

    /// The due date of a loan inside the month of `date` (nil if the loan is not due yet that month).
    private func dueDate(_ loan: Loan, inMonthOf date: Date) -> Date? {
        let target = monthStart(date)
        guard target >= monthStart(loan.nextDueDate) else { return nil }
        var comps = cal.dateComponents([.year, .month], from: target)
        comps.day = loan.dueDay
        return cal.date(from: comps)
    }

    private func dues(on day: Date) -> [Loan] {
        loans.filter { loan in
            guard let due = dueDate(loan, inMonthOf: day) else { return false }
            return cal.isDate(due, inSameDayAs: day)
        }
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
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    VStack(spacing: 12) {
                        header
                        weekdayRow
                        grid
                    }
                    .cardStyle()

                    VStack(alignment: .leading, spacing: 10) {
                        Text(selected.formatted(date: .complete, time: .omitted))
                            .font(.headline)
                        let items = dues(on: selected)
                        if items.isEmpty {
                            Text("No payments on this day.")
                                .foregroundStyle(Color.secondary)
                                .cardStyle()
                        } else {
                            ForEach(items) { loan in
                                LoanRowView(loan: loan).cardStyle()
                            }
                        }
                    }
                }
                .padding()
            }
            .background(Theme.background)
            .navigationTitle("Calendar")
        }
    }

    private var header: some View {
        HStack {
            Button { changeMonth(-1) } label: { Image(systemName: "chevron.left") }
            Spacer()
            Text(month.formatted(.dateTime.month(.wide).year())).font(.headline)
            Spacer()
            Button { changeMonth(1) } label: { Image(systemName: "chevron.right") }
        }
    }

    private var weekdayRow: some View {
        HStack {
            ForEach(Array(weekdaySymbols.enumerated()), id: \.offset) { _, symbol in
                Text(symbol)
                    .font(.caption.bold())
                    .foregroundStyle(Color.secondary)
                    .frame(maxWidth: .infinity)
            }
        }
    }

    private var grid: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 8) {
            ForEach(Array(days.enumerated()), id: \.offset) { _, day in
                if let day {
                    dayCell(day)
                } else {
                    Color.clear.frame(height: 40)
                }
            }
        }
    }

    private func dayCell(_ day: Date) -> some View {
        let isSelected = cal.isDate(day, inSameDayAs: selected)
        let isToday = cal.isDateInToday(day)
        let hasDue = !dues(on: day).isEmpty
        return Button {
            selected = day
        } label: {
            VStack(spacing: 3) {
                Text("\(cal.component(.day, from: day))")
                    .font(.subheadline.weight(isToday ? .bold : .regular))
                    .foregroundStyle(isSelected ? Color.white : Color.primary)
                Circle()
                    .fill(hasDue ? (isSelected ? Color.white : Theme.brand) : Color.clear)
                    .frame(width: 6, height: 6)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 40)
            .background(isSelected ? Theme.brand : Color.clear,
                        in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func changeMonth(_ delta: Int) {
        guard let new = cal.date(byAdding: .month, value: delta, to: month) else { return }
        month = new
        selected = cal.isDate(new, equalTo: Date(), toGranularity: .month) ? Date() : monthStart(new)
    }
}
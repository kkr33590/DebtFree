import SwiftUI
import SwiftData
import Charts

struct DebtGroup: Identifiable {
    let id: String
    let title: String
    let color: Color
    let amount: Double
}

struct DashboardView: View {
    @Query(sort: \Loan.nextDueDate) private var allLoans: [Loan]
    private let cal = Calendar.current

    private var loans: [Loan] { allLoans.filter { !$0.isClosed } }
    private var totalDebt: Double { loans.reduce(0) { $0 + $1.balance } }
    private var overdueCount: Int { loans.filter { $0.isOverdue }.count }

    private var dueThisMonth: [Loan] {
        let end = cal.dateInterval(of: .month, for: Date())?.end ?? Date()
        return loans.filter { $0.nextDueDate < end }
    }

    private var paidThisMonth: Int {
        allLoans.filter { loan in
            guard let d = loan.lastPaidDate else { return false }
            return cal.isDate(d, equalTo: Date(), toGranularity: .month)
        }.count
    }

    private var groups: [DebtGroup] {
        func sum(_ match: (LoanType) -> Bool) -> Double {
            loans.filter { match($0.type) }.reduce(0) { $0 + $1.balance }
        }
        let all = [
            DebtGroup(id: "loans", title: "Loans & EMIs", color: Theme.accent,
                      amount: sum { [.home, .vehicle, .personal, .education, .other].contains($0) }),
            DebtGroup(id: "gold", title: "Gold loans", color: Theme.gold,
                      amount: sum { $0 == .gold }),
            DebtGroup(id: "card", title: "Credit cards", color: Theme.purple,
                      amount: sum { $0 == .card }),
            DebtGroup(id: "chitty", title: "Chitty / Kuri", color: Theme.orange,
                      amount: sum { $0 == .chitty })
        ]
        return all.filter { $0.amount > 0 }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                if loans.isEmpty {
                    ContentUnavailableView(
                        "No loans yet",
                        systemImage: "banknote",
                        description: Text("Open the Loans tab and tap + Add loan.")
                    )
                    .padding(.top, 80)
                } else {
                    VStack(alignment: .leading, spacing: 22) {
                        Text("Your money\nat a glance")
                            .font(.system(size: 34, weight: .light, design: .rounded))
                            .foregroundStyle(Theme.ink)
                        if let next = loans.first { nextUpCard(next) }
                        dueSection
                        totalCard
                        debtSplit
                    }
                    .padding(.horizontal)
                    .padding(.top, 8)
                    .padding(.bottom, 24)
                }
            }
            .background(Theme.background)
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    // MARK: Next up

    private func nextUpCard(_ loan: Loan) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(overdueCount > 0 ? "Next up · \(overdueCount) overdue" : "Next up · Nothing overdue")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.8))
            HStack(alignment: .firstTextBaseline) {
                Text(loan.name)
                Spacer()
                Text(Money.format(loan.emi))
            }
            .font(.title2.weight(.medium))
            .foregroundStyle(.white)
            Text(loan.nextDueDate.formatted(.dateTime.day().month(.abbreviated)))
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.8))
            Button {
                withAnimation { loan.markPaid() }
            } label: {
                Text("Mark paid")
                    .font(.headline)
                    .foregroundStyle(Theme.brand)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(.white, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.gradient, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .sensoryFeedback(.success, trigger: loan.balance)
    }

    // MARK: Due this month

    private var dueSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Due this month").font(.title3.weight(.medium))
                Spacer()
                Text(Date().formatted(.dateTime.month(.wide).year()))
                    .font(.subheadline)
                    .foregroundStyle(Theme.muted)
            }
            segments
            if dueThisMonth.isEmpty {
                Text("Nothing left to pay this month.")
                    .foregroundStyle(Theme.muted)
                    .padding(.vertical, 8)
            } else {
                VStack(spacing: 0) {
                    ForEach(dueThisMonth) { loan in
                        DueRow(loan: loan)
                        if loan.id != dueThisMonth.last?.id { Divider() }
                    }
                }
            }
        }
        .foregroundStyle(Theme.ink)
    }

    private var segments: some View {
        let total = max(1, paidThisMonth + dueThisMonth.count)
        return HStack(spacing: 4) {
            ForEach(0..<total, id: \.self) { i in
                Capsule()
                    .fill(i < paidThisMonth ? Theme.accent : Theme.accent.opacity(0.18))
                    .frame(height: 4)
            }
        }
    }

    // MARK: Total

    private var totalCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Total you owe").font(.subheadline).foregroundStyle(Theme.muted)
            Text(Money.format(totalDebt))
                .font(.system(size: 38, weight: .semibold, design: .rounded))
            HStack(spacing: 12) {
                tile("Due this month", Money.format(dueThisMonth.reduce(0) { $0 + $1.emi }))
                tile("Paid this month", "\(paidThisMonth)/\(paidThisMonth + dueThisMonth.count)")
            }
        }
        .cardStyle()
        .foregroundStyle(Theme.ink)
    }

    private func tile(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.subheadline).foregroundStyle(Theme.muted)
            Text(value).font(.title3.weight(.medium)).lineLimit(1).minimumScaleFactor(0.7)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.accent.opacity(0.10), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    // MARK: Where your debt is

    private var debtSplit: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Where your debt is").font(.title3.weight(.medium))
            HStack(spacing: 16) {
                Chart(groups) { g in
                    SectorMark(angle: .value("Owed", g.amount),
                               innerRadius: .ratio(0.72),
                               angularInset: 1.5)
                        .foregroundStyle(g.color)
                }
                .frame(width: 120, height: 120)
                .overlay {
                    VStack(spacing: 0) {
                        Text(Money.compact(totalDebt)).font(.headline)
                        Text("total owed").font(.system(size: 9)).foregroundStyle(Theme.muted)
                    }
                }
                VStack(spacing: 10) {
                    ForEach(groups) { g in
                        HStack(spacing: 8) {
                            Circle().fill(g.color).frame(width: 12, height: 12)
                            Text(g.title).font(.subheadline).lineLimit(2)
                            Spacer(minLength: 4)
                            Text(Money.format(g.amount)).font(.subheadline.weight(.medium))
                        }
                    }
                }
            }
        }
        .cardStyle()
        .foregroundStyle(Theme.ink)
    }
}

private struct DueRow: View {
    let loan: Loan

    var body: some View {
        HStack(spacing: 12) {
            VStack(spacing: 0) {
                Text(loan.nextDueDate.formatted(.dateTime.day()))
                    .font(.title3.weight(.medium))
                Text(loan.nextDueDate.formatted(.dateTime.month(.abbreviated)))
                    .font(.caption)
                    .foregroundStyle(Theme.muted)
            }
            .frame(width: 40)

            VStack(alignment: .leading, spacing: 6) {
                Text(loan.name).font(.headline.weight(.regular)).lineLimit(1)
                Chip(text: loan.isOverdue ? "Overdue" : loan.type.title,
                     color: loan.isOverdue ? Color.red : Theme.brand)
            }

            Spacer(minLength: 4)

            Text(Money.format(loan.emi)).font(.subheadline.weight(.medium))

            Button("Mark paid") { loan.markPaid() }
                .buttonStyle(SoftButtonStyle())
        }
        .padding(.vertical, 10)
    }
}
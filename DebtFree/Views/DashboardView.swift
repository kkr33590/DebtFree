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
    @Query(filter: #Predicate<MoneyEntry> { $0.isSettled == false })
    private var openEntries: [MoneyEntry]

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

    private var cardsWithLimit: [Loan] {
        loans.filter { $0.type == .card && $0.creditLimit > 0 }
    }

    private var groups: [DebtGroup] {
        func sum(_ match: (LoanType) -> Bool) -> Double {
            loans.filter { match($0.type) }.reduce(0) { $0 + $1.balance }
        }
        let all = [
            DebtGroup(id: "loans", title: String(localized: "Loans & EMIs"), color: Theme.accent,
                      amount: sum { [.home, .vehicle, .personal, .education, .other].contains($0) }),
            DebtGroup(id: "gold", title: String(localized: "Gold loans"), color: Theme.gold,
                      amount: sum { $0 == .gold }),
            DebtGroup(id: "card", title: String(localized: "Credit cards"), color: Theme.purple,
                      amount: sum { $0 == .card }),
            DebtGroup(id: "paylater", title: String(localized: "Pay Later"), color: Color.blue,
                      amount: sum { $0 == .payLater }),
            DebtGroup(id: "chitty", title: String(localized: "Chitty / Kuri"), color: Theme.orange,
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
                        description: Text("Open Loans & EMIs from the bottom bar and tap + Add loan.")
                    )
                    .padding(.top, 80)
                } else {
                    VStack(alignment: .leading, spacing: 22) {
                        Text("Your money\nat a glance")
                            .font(.appSize(34, .light, rounded: true))
                            .foregroundStyle(Theme.ink)
                        if let next = loans.first { nextUpCard(next) }
                        dueSection
                        totalCard
                        debtFreeCard
                        debtSplit
                        if !cardsWithLimit.isEmpty { cardUse }
                        if !openEntries.isEmpty { lentCard }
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
        let shape = RoundedRectangle(cornerRadius: 26, style: .continuous)
        return VStack(alignment: .leading, spacing: 12) {
            Group {
                if overdueCount > 0 {
                    Text("Next up · \(overdueCount) overdue")
                } else {
                    Text("Next up · Nothing overdue")
                }
            }
            .font(.app(.subheadline))
            .foregroundStyle(.white.opacity(0.8))
            HStack(alignment: .firstTextBaseline) {
                Text(loan.name)
                Spacer()
                Text(Money.format(loan.emi))
            }
            .font(.app(.title2, .medium))
            .foregroundStyle(.white)
            Text(loan.nextDueDate.formatted(.dateTime.day().month(.abbreviated)))
                .font(.app(.subheadline))
                .foregroundStyle(.white.opacity(0.8))
            Button {
                withAnimation { loan.markPaid() }
            } label: {
                Text("Mark paid")
                    .font(.app(.headline))
                    .foregroundStyle(Theme.brand)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(.white, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.gradient, in: shape)
        .borderBeam(shape)
        .sensoryFeedback(.success, trigger: loan.balance)
    }

    // MARK: Due this month

    private var dueSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Due this month").font(.app(.title3, .medium))
                Spacer()
                Text(Date().formatted(.dateTime.month(.wide).year()))
                    .font(.app(.subheadline))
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
            Text("Total you owe").font(.app(.subheadline)).foregroundStyle(Theme.muted)
            Text(Money.format(totalDebt))
                .font(.appSize(38, .semibold, rounded: true))
            HStack(spacing: 12) {
                tile("Due this month", Money.format(dueThisMonth.reduce(0) { $0 + $1.emi }))
                tile("Paid this month", "\(paidThisMonth)/\(paidThisMonth + dueThisMonth.count)")
            }
        }
        .cardStyle()
        .foregroundStyle(Theme.ink)
    }

    private func tile(_ title: LocalizedStringKey, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.app(.subheadline)).foregroundStyle(Theme.muted)
            Text(value).font(.app(.title3, .medium)).lineLimit(1).minimumScaleFactor(0.7)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.accent.opacity(0.10), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    // MARK: Debt-free by

    private var debtFreeCard: some View {
        let plan = DebtPlanner.simulate(
            loans.map { DebtPlanner.Item(balance: $0.balance, rate: $0.interestRate, emi: $0.emi) },
            extra: 0,
            strategy: .avalanche)
        let date = cal.date(byAdding: .month, value: plan.months, to: Date()) ?? Date()
        let goldInk = Color.dynamic(light: Color(red: 0.55, green: 0.33, blue: 0.04),
                                    dark: Theme.gold)

        return VStack(alignment: .leading, spacing: 6) {
            Text("Debt-free by").font(.app(.subheadline)).foregroundStyle(Theme.muted)
            if plan.finished {
                Text(date.formatted(.dateTime.month(.abbreviated).year()))
                    .font(.appSize(30, .semibold, rounded: true))
                    .foregroundStyle(goldInk)
                Text("With your current EMIs · \(plan.months) months")
                    .font(.app(.footnote))
                    .foregroundStyle(Theme.muted)
            } else {
                Text("Not reachable yet")
                    .font(.appSize(26, .semibold, rounded: true))
                    .foregroundStyle(goldInk)
                Text("Your EMIs do not cover the interest. Open Debt-Free Plan to try an extra amount.")
                    .font(.app(.footnote))
                    .foregroundStyle(Theme.muted)
            }
        }
        .cardStyle()
        .foregroundStyle(Theme.ink)
    }

    // MARK: Where your debt is

    private var debtSplit: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Where your debt is").font(.app(.title3, .medium))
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
                        Text(Money.compact(totalDebt)).font(.app(.headline))
                        Text("total owed").font(.appSize(9)).foregroundStyle(Theme.muted)
                    }
                }
                VStack(spacing: 10) {
                    ForEach(groups) { g in
                        HStack(spacing: 8) {
                            Circle().fill(g.color).frame(width: 12, height: 12)
                            Text(g.title).font(.app(.subheadline)).lineLimit(2)
                            Spacer(minLength: 4)
                            Text(Money.format(g.amount)).font(.app(.subheadline, .medium))
                        }
                    }
                }
            }
        }
        .cardStyle()
        .foregroundStyle(Theme.ink)
    }

    // MARK: Credit card use

    private var cardUse: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Credit card use").font(.app(.title3, .medium))
            Text("Try to keep each card under 30% of its limit.")
                .font(.app(.subheadline))
                .foregroundStyle(Theme.muted)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 18) {
                ForEach(cardsWithLimit) { loan in
                    CardGauge(loan: loan)
                }
            }
        }
        .cardStyle()
        .foregroundStyle(Theme.ink)
    }

    // MARK: Lent & borrowed

    private var lentCard: some View {
        let owedToMe = openEntries.filter { $0.isLent }.reduce(0) { $0 + $1.amount }
        let iOwe = openEntries.filter { !$0.isLent }.reduce(0) { $0 + $1.amount }

        return VStack(alignment: .leading, spacing: 12) {
            Text("Lent & borrowed").font(.app(.title3, .medium))
            Text("Money between you and friends or family.")
                .font(.app(.subheadline))
                .foregroundStyle(Theme.muted)
            HStack {
                Text("Others owe you").foregroundStyle(Theme.muted)
                Spacer()
                Text(Money.format(owedToMe))
                    .font(.app(.title3, .semibold))
                    .foregroundStyle(Theme.brand)
            }
            Divider()
            HStack {
                Text("You owe others").foregroundStyle(Theme.muted)
                Spacer()
                Text(Money.format(iOwe))
                    .font(.app(.title3, .semibold))
                    .foregroundStyle(Color.red)
            }
        }
        .cardStyle()
        .foregroundStyle(Theme.ink)
    }
}

private struct CardGauge: View {
    let loan: Loan

    private var used: Double {
        min(1, loan.balance / max(loan.creditLimit, 1))
    }

    private var color: Color {
        if used <= 0.3 { return Theme.accent }
        if used <= 0.5 { return Theme.gold }
        return Color.red
    }

    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                Circle()
                    .trim(from: 0.5, to: 1.0)
                    .stroke(Theme.border, style: StrokeStyle(lineWidth: 12, lineCap: .round))
                Circle()
                    .trim(from: 0.5, to: 0.5 + 0.5 * used)
                    .stroke(color, style: StrokeStyle(lineWidth: 12, lineCap: .round))
            }
            .frame(width: 104, height: 104)
            .padding(6)
            .frame(height: 64, alignment: .top)
            .clipped()
            .overlay(alignment: .bottom) {
                Text("\(Int(used * 100))%")
                    .font(.app(.title3, .semibold))
            }

            Text(loan.name)
                .font(.app(.subheadline, .medium))
                .lineLimit(1)
            Text("\(Money.compact(loan.balance)) / \(Money.compact(loan.creditLimit))")
                .font(.app(.caption))
                .foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct DueRow: View {
    let loan: Loan

    var body: some View {
        HStack(spacing: 12) {
            VStack(spacing: 0) {
                Text(loan.nextDueDate.formatted(.dateTime.day()))
                    .font(.app(.title3, .medium))
                Text(loan.nextDueDate.formatted(.dateTime.month(.abbreviated)))
                    .font(.app(.caption))
                    .foregroundStyle(Theme.muted)
            }
            .frame(width: 40)

            VStack(alignment: .leading, spacing: 6) {
                Text(loan.name).font(.app(.headline, .regular)).lineLimit(1)
                Chip(text: loan.isOverdue ? String(localized: "Overdue") : loan.type.title,
                     color: loan.isOverdue ? Color.red : Theme.brand)
            }

            Spacer(minLength: 4)

            Text(Money.format(loan.emi)).font(.app(.subheadline, .medium))

            Button("Mark paid") { loan.markPaid() }
                .buttonStyle(SoftButtonStyle())
        }
        .padding(.vertical, 10)
    }
}
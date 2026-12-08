import SwiftUI
import SwiftData
import Charts

enum PlanStrategy: String, CaseIterable, Identifiable {
    case avalanche, snowball

    var id: String { rawValue }

    var title: String {
        self == .avalanche
            ? String(localized: "Highest interest")
            : String(localized: "Smallest balance")
    }

    var hint: String {
        self == .avalanche
            ? String(localized: "Highest interest first (avalanche) saves the most money.")
            : String(localized: "Smallest balance first (snowball) clears debts quickly and keeps you motivated.")
    }
}

struct PlanResult {
    var months: Int
    var totalInterest: Double
    var balances: [Double]
    var finished: Bool
}

enum DebtPlanner {
    struct Item {
        var balance: Double
        var rate: Double
        var emi: Double
    }

    /// Month-by-month payoff simulation. The total monthly budget (all EMIs + extra) stays
    /// the same, so the EMI of a cleared debt rolls over to the next one.
    static func simulate(_ items: [Item], extra: Double, strategy: PlanStrategy) -> PlanResult {
        var bal = items.map { $0.balance }
        let monthlyRates = items.map { $0.rate / 1200 }
        let budgetBase = items.reduce(0) { $0 + $1.emi } + extra
        var totalInterest = 0.0
        var series = [bal.reduce(0, +)]
        var month = 0

        guard budgetBase > 0 else {
            return PlanResult(months: 0, totalInterest: 0, balances: series, finished: false)
        }

        while bal.contains(where: { $0 > 0.5 }) && month < 600 {
            month += 1

            for i in bal.indices where bal[i] > 0 {
                let interest = bal[i] * monthlyRates[i]
                bal[i] += interest
                totalInterest += interest
            }

            var budget = budgetBase

            // 1. minimum payment on every open debt
            for i in bal.indices where bal[i] > 0 {
                let pay = min(items[i].emi, bal[i], budget)
                bal[i] -= pay
                budget -= pay
            }

            // 2. everything left goes to the priority debt
            if budget > 0 {
                let open = bal.indices.filter { bal[$0] > 0.5 }
                let order: [Int]
                switch strategy {
                case .avalanche:
                    order = open.sorted { items[$0].rate > items[$1].rate }
                case .snowball:
                    order = open.sorted { bal[$0] < bal[$1] }
                }
                for i in order where budget > 0 {
                    let pay = min(bal[i], budget)
                    bal[i] -= pay
                    budget -= pay
                }
            }

            series.append(bal.reduce(0, +))
        }

        let finished = !bal.contains(where: { $0 > 0.5 })
        return PlanResult(months: month, totalInterest: totalInterest,
                          balances: series, finished: finished)
    }
}

private struct PlanPoint: Identifiable {
    let month: Int
    let value: Double
    let series: String
    var id: String { "\(series)-\(month)" }
}

struct DebtPlanView: View {
    @Query(filter: #Predicate<Loan> { $0.isClosed == false })
    private var loans: [Loan]

    @State private var extra = "3000"
    @State private var strategy: PlanStrategy = .avalanche
    @FocusState private var extraFocused: Bool

    private var items: [DebtPlanner.Item] {
        loans.map { DebtPlanner.Item(balance: $0.balance, rate: $0.interestRate, emi: $0.emi) }
    }

    private var extraValue: Double { max(0, Double(extra) ?? 0) }

    var body: some View {
        let plan = DebtPlanner.simulate(items, extra: extraValue, strategy: strategy)
        let base = DebtPlanner.simulate(items, extra: 0, strategy: strategy)

        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Debt-Free\nPlan")
                    .font(.appSize(24, .light, rounded: true))
                    .foregroundStyle(Theme.ink)

                if items.isEmpty {
                    ContentUnavailableView(
                        "No debts yet",
                        systemImage: "chart.line.downtrend.xyaxis",
                        description: Text("Add a loan, card or chitty first. Then your plan appears here.")
                    )
                } else {
                    settings
                    resultCard(plan)
                    statsCard(plan: plan, base: base)
                    chartCard(plan: plan, base: base)
                    Text("Every payment uses the EMI or minimum due you entered. Credit cards are counted at their minimum due, so paying a card in full clears it sooner.")
                        .font(.app(.footnote))
                        .foregroundStyle(Theme.muted)
                }
            }
            .padding(.horizontal, 14)
            .padding(.top, 4)
            .padding(.bottom, 16)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Theme.background)
    }

    // MARK: Settings

    private var settings: some View {
        let fieldShape = RoundedRectangle(cornerRadius: 11, style: .continuous)
        return VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Extra you can pay each month (₹)")
                    .font(.app(.subheadline))
                    .foregroundStyle(Theme.muted)
                TextField("0", text: $extra)
                    .keyboardType(.decimalPad)
                    .focused($extraFocused)
                    .padding(9)
                    .background(Theme.field, in: fieldShape)
                    .overlay(fieldShape.strokeBorder(Theme.border, lineWidth: 0.75))
                    .borderBeam(fieldShape, active: extraFocused)
            }

            Text("Which debt first?")
                .font(.app(.subheadline))
                .foregroundStyle(Theme.muted)
            Picker("Strategy", selection: $strategy) {
                ForEach(PlanStrategy.allCases) { s in
                    Text(s.title).tag(s)
                }
            }
            .pickerStyle(.segmented)

            Text(strategy.hint)
                .font(.app(.footnote))
                .foregroundStyle(Theme.muted)
        }
        .cardStyle()
        .foregroundStyle(Theme.ink)
    }

    // MARK: Result

    private func dateText(_ months: Int) -> String {
        let date = Calendar.current.date(byAdding: .month, value: months, to: Date()) ?? Date()
        return date.formatted(.dateTime.month(.abbreviated).year())
    }

    private func resultCard(_ plan: PlanResult) -> some View {
        let shape = RoundedRectangle(cornerRadius: 20, style: .continuous)
        return VStack(alignment: .leading, spacing: 6) {
            Text("Debt-free by")
                .font(.app(.subheadline))
                .foregroundStyle(.white.opacity(0.8))
            if plan.finished {
                Text(dateText(plan.months))
                    .font(.appSize(30, .semibold, rounded: true))
                    .foregroundStyle(.white)
                Text("\(plan.months) months from now")
                    .font(.app(.subheadline))
                    .foregroundStyle(.white.opacity(0.8))
            } else {
                Text("Not reachable yet")
                    .font(.appSize(24, .semibold, rounded: true))
                    .foregroundStyle(.white)
                Text("Your payments do not cover the interest. Add an extra amount or raise an EMI.")
                    .font(.app(.subheadline))
                    .foregroundStyle(.white.opacity(0.8))
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.gradient, in: shape)
        .borderBeam(shape)
    }

    private func statsCard(plan: PlanResult, base: PlanResult) -> some View {
        let sooner = max(0, base.months - plan.months)
        return VStack(spacing: 8) {
            row("Extra each month", Money.format(extraValue))
            Divider()
            row("Total interest", plan.finished ? Money.format(plan.totalInterest) : "-")
            if plan.finished && base.finished && extraValue > 0 {
                Divider()
                row("Interest saved with the extra",
                    Money.format(max(0, base.totalInterest - plan.totalInterest)),
                    highlight: true)
                Divider()
                row("Debt-free sooner by",
                    String(localized: "\(sooner) months"),
                    highlight: true)
            }
        }
        .cardStyle()
        .foregroundStyle(Theme.ink)
    }

    private func row(_ title: LocalizedStringKey, _ value: String, highlight: Bool = false) -> some View {
        HStack {
            Text(title).foregroundStyle(Theme.muted)
            Spacer()
            Text(value)
                .font(.app(.body, .semibold))
                .foregroundStyle(highlight ? Theme.brand : Theme.ink)
        }
    }

    // MARK: Chart

    private func points(_ series: [Double], _ name: String) -> [PlanPoint] {
        guard !series.isEmpty else { return [] }
        let step = max(1, series.count / 60)
        var out: [PlanPoint] = []
        var i = 0
        while i < series.count {
            out.append(PlanPoint(month: i, value: series[i], series: name))
            i += step
        }
        if (series.count - 1) % step != 0 {
            out.append(PlanPoint(month: series.count - 1, value: series[series.count - 1], series: name))
        }
        return out
    }

    private func chartCard(plan: PlanResult, base: PlanResult) -> some View {
        let nameA = String(localized: "With your plan")
        let nameB = String(localized: "Without extra payment")
        let data = points(plan.balances, nameA) + points(base.balances, nameB)
        return VStack(alignment: .leading, spacing: 8) {
            Text("Your road to debt-free").font(.app(.title3, .medium))
            Text("How your total debt comes down month by month.")
                .font(.app(.subheadline))
                .foregroundStyle(Theme.muted)
            Chart(data) { p in
                LineMark(x: .value("Month", p.month),
                         y: .value("Owed", p.value))
                    .foregroundStyle(by: .value("Plan", p.series))
            }
            .chartForegroundStyleScale([
                nameA: Theme.accent,
                nameB: Theme.gold
            ])
            .chartYAxis {
                AxisMarks(position: .leading) { value in
                    AxisGridLine()
                    AxisValueLabel {
                        if let v = value.as(Double.self) {
                            Text(Money.compact(v))
                        }
                    }
                }
            }
            .chartXAxisLabel("Months from now")
            .chartLegend(position: .bottom)
            .frame(height: 180)
        }
        .cardStyle()
        .foregroundStyle(Theme.ink)
    }
}
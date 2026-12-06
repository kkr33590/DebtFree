import SwiftUI
import SwiftData

struct DashboardView: View {
    @Query(filter: #Predicate<Loan> { $0.isClosed == false },
           sort: \Loan.nextDueDate)
    private var loans: [Loan]

    private var totalDebt: Double { loans.reduce(0) { $0 + $1.balance } }
    private var totalPrincipal: Double { loans.reduce(0) { $0 + $1.principal } }

    private var paidFraction: Double {
        guard totalPrincipal > 0 else { return 0 }
        return max(0, min(1, 1 - totalDebt / totalPrincipal))
    }

    private var dueThisMonth: [Loan] {
        let end = Calendar.current.dateInterval(of: .month, for: Date())?.end ?? Date()
        return loans.filter { $0.nextDueDate < end }
    }

    private var overdueCount: Int { loans.filter { $0.isOverdue }.count }

    var body: some View {
        NavigationStack {
            ScrollView {
                if loans.isEmpty {
                    ContentUnavailableView(
                        "No loans yet",
                        systemImage: "banknote",
                        description: Text("Open the Loans tab and tap + to add your first EMI.")
                    )
                    .padding(.top, 80)
                } else {
                    VStack(spacing: 16) {
                        hero
                        stats
                        if overdueCount > 0 { overdueBanner }
                        upcoming
                    }
                    .padding()
                }
            }
            .background(Theme.background)
            .navigationTitle("Debt-Free")
        }
    }

    private var hero: some View {
        HStack {
            VStack(alignment: .leading, spacing: 6) {
                Text("Total you owe")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.8))
                Text(Money.format(totalDebt))
                    .font(.system(size: 36, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text("\(Int(paidFraction * 100))% paid off so far")
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.8))
            }
            Spacer()
            ZStack {
                Circle().stroke(.white.opacity(0.25), lineWidth: 8)
                Circle()
                    .trim(from: 0, to: paidFraction)
                    .stroke(.white, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Text("\(Int(paidFraction * 100))%")
                    .font(.caption.bold())
                    .foregroundStyle(.white)
            }
            .frame(width: 68, height: 68)
        }
        .padding(20)
        .background(Theme.gradient, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
    }

    private var stats: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Due this month").font(.caption).foregroundStyle(Color.secondary)
                Text(Money.format(dueThisMonth.reduce(0) { $0 + $1.emi }))
                    .font(.title3.bold())
                Text("\(dueThisMonth.count) payment(s)")
                    .font(.caption).foregroundStyle(Color.secondary)
            }
            .cardStyle()

            VStack(alignment: .leading, spacing: 4) {
                Text("Active loans").font(.caption).foregroundStyle(Color.secondary)
                Text("\(loans.count)").font(.title3.bold())
                Text("being tracked").font(.caption).foregroundStyle(Color.secondary)
            }
            .cardStyle()
        }
    }

    private var overdueBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
            Text("\(overdueCount) payment(s) overdue. Open Loans and mark them paid.")
                .font(.subheadline)
        }
        .foregroundStyle(.red)
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.red.opacity(0.12),
                    in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var upcoming: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Upcoming").font(.title3.bold())
            ForEach(Array(loans.prefix(5))) { loan in
                LoanRowView(loan: loan).cardStyle()
            }
        }
    }
}
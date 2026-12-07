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
        func sum(_ match: (Loan
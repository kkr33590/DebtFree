import SwiftUI
import SwiftData

enum DebtSection {
    case loans, cards, chitty, payLater

    var title: String {
        switch self {
        case .loans: return "Loans & EMIs"
        case .cards: return "Credit Cards"
        case .chitty: return "Chitty & Kuri"
        case .payLater: return "Pay Later"
        }
    }

    var subtitle: String {
        switch self {
        case .loans: return "Home, vehicle, personal, education, gold loans and cooperative bank loans."
        case .cards: return "Limit, current bill and due date for each card."
        case .chitty: return "KSFE and private chitty or kuri."
        case .payLater: return "Amazon Pay Later, Flipkart Pay Later, Simpl, LazyPay and similar."
        }
    }

    var addButton: String {
        switch self {
        case .loans: return "+ Add loan"
        case .cards: return "+ Add card"
        case .chitty: return "+ Add chitty"
        case .payLater: return "+ Add due"
        }
    }

    var addTitle: String {
        switch self {
        case .loans: return "Add Loan"
        case .cards: return "Add Card"
        case .chitty: return "Add Chitty"
        case .payLater: return "Add Pay Later"
        }
    }

    var types: [LoanType] {
        switch self {
        case .loans: return [.home, .vehicle, .personal, .education, .gold, .other]
        case .cards: return [.card]
        case .chitty: return [.chitty]
        case .payLater: return [.payLater]
        }
    }
}

struct LoansView: View {
    let section: DebtSection

    @Query(sort: \Loan.nextDueDate) private var allLoans: [Loan]
    @State private var showAdd = false

    private var loans: [Loan] {
        allLoans.filter { section.types.contains($0.type) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(section.title)
                        .font(.system(size: 34, weight: .light, design: .rounded))
                        .foregroundStyle(Theme.ink)
                    Text(section.subtitle)
                        .foregroundStyle(Theme.muted)

                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            Text("Your list").font(.title3.weight(.medium))
                            Spacer()
                            Button { showAdd = true } label: {
                                Text(section.addButton)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 12)
                                    .background(Theme.brand,
                                                in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            }
                        }
                        if loans.isEmpty {
                            Text("Nothing here yet. Tap the green button to add one.")
                                .foregroundStyle(Theme.muted)
                        }
                        ForEach(loans) { loan in
                            NavigationLink(value: loan) { LoanCard(loan: loan) }
                                .buttonStyle(.plain)
                        }
                    }
                    .cardStyle()
                    .foregroundStyle(Theme.ink)
                }
                .padding()
            }
            .background(Theme.background)
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Loan.self) { LoanDetailView(loan: $0) }
            .sheet(isPresented: $showAdd) { AddLoanView(section: section) }
        }
    }
}

private struct LoanCard: View {
    let loan: Loan

    private var endText: String? {
        guard !loan.isClosed, loan.type != .card, let n = loan.monthsLeft else { return nil }
        let end = Calendar.current.date(byAdding: .month, value: max(0, n - 1),
                                        to: loan.nextDueDate) ?? loan.nextDueDate
        return "About \(n) payments left · Ends about "
            + end.formatted(.dateTime.month(.abbreviated).year())
    }

    private var usedFraction: Double? {
        guard loan.type == .card, loan.creditLimit > 0 else { return nil }
        return min(1, loan.balance / loan.creditLimit)
    }

    private var gaugeColor: Color {
        guard let f = usedFraction else { return Theme.accent }
        if f <= 0.3 { return Theme.accent }
        if f <= 0.5 { return Theme.gold }
        return Color.red
    }

    private var stats: [(String, String)] {
        switch loan.type {
        case .card:
            let hasLimit = loan.creditLimit > 0
            let used = hasLimit ? "\(Int(loan.balance / loan.creditLimit * 100))%" : "-"
            return [("Bill", Money.format(loan.balance)),
                    ("Limit", hasLimit ? Money.format(loan.creditLimit) : "-"),
                    ("Used", used)]
        case .chitty:
            let left = loan.monthsLeft.map { "\($0)" } ?? "-"
            return [("Still to pay", Money.format(loan.balance)),
                    ("Monthly", Money.format(loan.emi)),
                    ("Months left", left)]
        default:
            return [("Balance", Money.format(loan.balance)),
                    ("EMI", Money.format(loan.emi)),
                    ("Interest", String(format: "%.1f%%", loan.interestRate))]
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(loan.name).font(.title3.weight(.medium))
                    HStack(spacing: 8) {
                        Chip(text: loan.type.title, color: Theme.brand)
                        if !loan.lender.isEmpty {
                            Text(loan.lender).font(.footnote).foregroundStyle(Theme.muted)
                        }
                    }
                }
                Spacer()
                Text(loan.isClosed ? "Closed" : "Details")
                    .font(.subheadline.weight(.medium))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Color.dynamic(light: .white, dark: Color.white.opacity(0.12)),
                                in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Theme.border))
            }

            HStack(alignment: .top) {
                ForEach(Array(stats.enumerated()), id: \.offset) { _, item in
                    stat(item.0, item.1)
                }
            }

            if let used = usedFraction {
                VStack(alignment: .leading, spacing: 6) {
                    ProgressView(value: used).tint(gaugeColor)
                    Text("Try to keep each card under 30% of its limit.")
                        .font(.footnote)
                        .foregroundStyle(Theme.muted)
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Due date").font(.subheadline).foregroundStyle(Theme.muted)
                Text("Due on \(loan.dueDay)").font(.title3.weight(.medium))
            }

            if let endText {
                Text(endText).font(.footnote).foregroundStyle(Theme.muted)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.dynamic(light: Color.white.opacity(0.7), dark: Color.white.opacity(0.05)),
                    in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Theme.border))
    }

    private func stat(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.subheadline).foregroundStyle(Theme.muted)
            Text(value)
                .font(.headline)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
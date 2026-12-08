import SwiftUI
import SwiftData

enum DebtSection {
    case loans, cards, chitty, payLater

    var title: String {
        switch self {
        case .loans: return String(localized: "Loans & EMIs")
        case .cards: return String(localized: "Credit Cards")
        case .chitty: return String(localized: "Chitty & Kuri")
        case .payLater: return String(localized: "Pay Later")
        }
    }

    var subtitle: String {
        switch self {
        case .loans:
            return String(localized: "Home, vehicle, personal, education, gold loans and cooperative bank loans.")
        case .cards:
            return String(localized: "Limit, current bill and due date for each card.")
        case .chitty:
            return String(localized: "KSFE and private chitty or kuri.")
        case .payLater:
            return String(localized: "Amazon Pay Later, Flipkart Pay Later, Simpl, LazyPay and similar.")
        }
    }

    var addButton: String {
        switch self {
        case .loans: return String(localized: "+ Add loan")
        case .cards: return String(localized: "+ Add card")
        case .chitty: return String(localized: "+ Add chitty")
        case .payLater: return String(localized: "+ Add due")
        }
    }

    var addTitle: String {
        switch self {
        case .loans: return String(localized: "Add Loan")
        case .cards: return String(localized: "Add Card")
        case .chitty: return String(localized: "Add Chitty")
        case .payLater: return String(localized: "Add Pay Later")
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
                VStack(alignment: .leading, spacing: 10) {
                    Text(section.title)
                        .font(.appSize(26, .light, rounded: true))
                        .foregroundStyle(Theme.ink)
                    Text(section.subtitle)
                        .font(.app(.footnote))
                        .foregroundStyle(Theme.muted)

                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("Your list").font(.app(.title3, .medium))
                            Spacer()
                            Button { showAdd = true } label: {
                                Text(section.addButton)
                                    .font(.app(.subheadline, .medium))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(Theme.brand,
                                                in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                            }
                        }
                        if loans.isEmpty {
                            Text("Nothing here yet. Tap the green button to add one.")
                                .font(.app(.footnote))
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
                .padding(.horizontal, 14)
                .padding(.top, 4)
                .padding(.bottom, 16)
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
        let endDate = end.formatted(.dateTime.month(.abbreviated).year())
        return String(localized: "About \(n) payments left · Ends about \(endDate)")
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
            return [(String(localized: "Bill"), Money.format(loan.balance)),
                    (String(localized: "Limit"), hasLimit ? Money.format(loan.creditLimit) : "-"),
                    (String(localized: "Used"), used)]
        case .chitty:
            let left = loan.monthsLeft.map { "\($0)" } ?? "-"
            return [(String(localized: "Still to pay"), Money.format(loan.balance)),
                    (String(localized: "Monthly"), Money.format(loan.emi)),
                    (String(localized: "Months left"), left)]
        default:
            return [(String(localized: "Balance"), Money.format(loan.balance)),
                    (String(localized: "EMI"), Money.format(loan.emi)),
                    (String(localized: "Interest"), String(format: "%.1f%%", loan.interestRate))]
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(loan.name).font(.app(.title3, .medium))
                    HStack(spacing: 6) {
                        Chip(text: loan.type.title, color: Theme.brand)
                        if !loan.lender.isEmpty {
                            Text(loan.lender).font(.app(.footnote)).foregroundStyle(Theme.muted)
                        }
                    }
                }
                Spacer()
                Text(loan.isClosed ? String(localized: "Closed") : String(localized: "Details"))
                    .font(.app(.subheadline, .medium))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Theme.field,
                                in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .strokeBorder(Theme.border, lineWidth: 0.75))
            }

            HStack(alignment: .top) {
                ForEach(Array(stats.enumerated()), id: \.offset) { _, item in
                    stat(item.0, item.1)
                }
            }

            if let used = usedFraction {
                VStack(alignment: .leading, spacing: 4) {
                    ProgressView(value: used).tint(gaugeColor)
                    Text("Try to keep each card under 30% of its limit.")
                        .font(.app(.footnote))
                        .foregroundStyle(Theme.muted)
                }
            }

            HStack {
                Text("Due date").font(.app(.subheadline)).foregroundStyle(Theme.muted)
                Spacer()
                Text("Due on \(loan.dueDay)").font(.app(.subheadline, .medium))
            }

            if let endText {
                Text(endText).font(.app(.footnote)).foregroundStyle(Theme.muted)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.dynamic(light: Color.white.opacity(0.7), dark: Color.white.opacity(0.05)),
                    in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
            .strokeBorder(Theme.border, lineWidth: 0.75))
    }

    private func stat(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.app(.subheadline)).foregroundStyle(Theme.muted)
            Text(value)
                .font(.app(.headline))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
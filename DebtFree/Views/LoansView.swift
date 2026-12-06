import SwiftUI
import SwiftData

struct LoansView: View {
    @Query(sort: \Loan.nextDueDate) private var loans: [Loan]
    @State private var showAdd = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Loans & EMIs")
                        .font(.system(size: 34, weight: .light, design: .rounded))
                        .foregroundStyle(Theme.ink)
                    Text("Home, vehicle, personal, education, gold loans and cooperative bank loans.")
                        .foregroundStyle(Theme.muted)

                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            Text("Your list").font(.title3.weight(.medium))
                            Spacer()
                            Button { showAdd = true } label: {
                                Text("+ Add loan")
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 12)
                                    .background(Theme.brand,
                                                in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            }
                        }
                        if loans.isEmpty {
                            Text("No loans yet. Tap + Add loan to start.")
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
            .sheet(isPresented: $showAdd) { AddLoanView() }
        }
    }
}

private struct LoanCard: View {
    let loan: Loan

    private var endText: String? {
        guard !loan.isClosed, let n = loan.monthsLeft else { return nil }
        let end = Calendar.current.date(byAdding: .month, value: max(0, n - 1),
                                        to: loan.nextDueDate) ?? loan.nextDueDate
        return "About \(n) EMIs left · Ends about "
            + end.formatted(.dateTime.month(.abbreviated).year())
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
                stat("Balance", Money.format(loan.balance))
                stat("EMI", Money.format(loan.emi))
                stat("Interest", String(format: "%.1f%%", loan.interestRate))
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
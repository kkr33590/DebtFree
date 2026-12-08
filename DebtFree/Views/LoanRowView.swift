import SwiftUI

struct LoanRowView: View {
    let loan: Loan

    private var subtitle: String {
        if loan.isClosed { return String(localized: "Closed") }
        let date = loan.nextDueDate.formatted(.dateTime.day().month(.abbreviated))
        return loan.isOverdue
            ? String(localized: "Overdue · \(date)")
            : String(localized: "Due \(date)")
    }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: loan.type.icon)
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(loan.type.color.gradient,
                            in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(loan.name).font(.app(.headline))
                Text(subtitle)
                    .font(.app(.caption))
                    .foregroundStyle(loan.isOverdue ? Color.red : Theme.muted)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text(Money.format(loan.emi)).font(.app(.headline))
                Text(Money.format(loan.balance))
                    .font(.app(.caption))
                    .foregroundStyle(Theme.muted)
            }
        }
    }
}
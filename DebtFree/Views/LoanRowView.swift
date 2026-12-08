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
        HStack(spacing: 10) {
            Image(systemName: loan.type.icon)
                .font(.system(size: 14))
                .foregroundStyle(.white)
                .frame(width: 32, height: 32)
                .background(loan.type.color.gradient,
                            in: RoundedRectangle(cornerRadius: 9, style: .continuous))

            VStack(alignment: .leading, spacing: 1) {
                Text(loan.name).font(.app(.headline))
                Text(subtitle)
                    .font(.app(.caption))
                    .foregroundStyle(loan.isOverdue ? Color.red : Theme.muted)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 1) {
                Text(Money.format(loan.emi)).font(.app(.headline))
                Text(Money.format(loan.balance))
                    .font(.app(.caption))
                    .foregroundStyle(Theme.muted)
            }
        }
    }
}
import SwiftUI

struct LoanRowView: View {
    let loan: Loan

    private var subtitle: String {
        if loan.isClosed { return "Closed" }
        let date = loan.nextDueDate.formatted(.dateTime.day().month(.abbreviated))
        return loan.isOverdue ? "Overdue · \(date)" : "Due \(date)"
    }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: loan.type.icon)
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(loan.type.color.gradient,
                            in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(loan.name).font(.headline)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(loan.isOverdue ? Color.red : Color.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text(Money.format(loan.emi)).font(.headline)
                Text("Bal " + Money.format(loan.balance))
                    .font(.caption)
                    .foregroundStyle(Color.secondary)
            }
        }
    }
}
import SwiftUI
import SwiftData

struct LoanDetailView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Bindable var loan: Loan
    @State private var confirmDelete = false

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                header
                details
                if !loan.isClosed {
                    Button {
                        loan.markPaid()
                    } label: {
                        Label("Mark this EMI as paid", systemImage: "checkmark.circle.fill")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Theme.gradient,
                                        in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .foregroundStyle(.white)
                    }
                    .sensoryFeedback(.success, trigger: loan.balance)
                }
                Button("Delete loan", role: .destructive) { confirmDelete = true }
                    .padding(.top, 8)
            }
            .padding()
        }
        .background(Theme.background)
        .navigationTitle(loan.name)
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("Delete this loan?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                context.delete(loan)
                dismiss()
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: loan.type.icon)
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(loan.type.color.gradient,
                                in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                VStack(alignment: .leading) {
                    Text(loan.type.title).font(.subheadline).foregroundStyle(Color.secondary)
                    if !loan.lender.isEmpty { Text(loan.lender).font(.footnote).foregroundStyle(Color.secondary) }
                }
            }
            Text(Money.format(loan.balance))
                .font(.system(size: 34, weight: .bold, design: .rounded))
            ProgressView(value: loan.paidFraction).tint(Theme.brand)
            Text(loan.isClosed ? "Fully paid. Congratulations!" : "\(Int(loan.paidFraction * 100))% paid off")
                .font(.footnote).foregroundStyle(Color.secondary)
        }
        .cardStyle()
    }

    private var details: some View {
        VStack(spacing: 12) {
            row("Monthly EMI", Money.format(loan.emi))
            Divider()
            row("Interest rate", String(format: "%.2f%% per year", loan.interestRate))
            Divider()
            row("Due day", "\(loan.dueDay) of every month")
            if !loan.isClosed {
                Divider()
                row("Next due", loan.nextDueDate.formatted(date: .abbreviated, time: .omitted))
            }
            Divider()
            row("Original amount", Money.format(loan.principal))
        }
        .cardStyle()
    }

    private func row(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title).foregroundStyle(Color.secondary)
            Spacer()
            Text(value).fontWeight(.medium)
        }
    }
}
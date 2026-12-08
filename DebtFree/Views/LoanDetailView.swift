import SwiftUI
import SwiftData

struct LoanDetailView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Bindable var loan: Loan
    @State private var confirmDelete = false
    @State private var showEdit = false

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                header
                details
                if !loan.isClosed {
                    Button {
                        loan.markPaid()
                    } label: {
                        Label("Mark this payment as paid", systemImage: "checkmark.circle.fill")
                            .font(.app(.headline))
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Theme.gradient,
                                        in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .foregroundStyle(.white)
                    }
                    .sensoryFeedback(.success, trigger: loan.balance)
                }
                Button("Delete", role: .destructive) { confirmDelete = true }
                    .padding(.top, 8)
            }
            .padding()
        }
        .background(Theme.background)
        .navigationTitle(loan.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Edit") { showEdit = true }
            }
        }
        .sheet(isPresented: $showEdit) { EditLoanView(loan: loan) }
        .confirmationDialog("Delete this entry?", isPresented: $confirmDelete, titleVisibility: .visible) {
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
                    Text(loan.type.title).font(.app(.subheadline)).foregroundStyle(Theme.muted)
                    if !loan.lender.isEmpty {
                        Text(loan.lender).font(.app(.footnote)).foregroundStyle(Theme.muted)
                    }
                }
            }
            Text(Money.format(loan.balance))
                .font(.appSize(34, .bold, rounded: true))
            ProgressView(value: loan.paidFraction).tint(Theme.brand)
            Group {
                if loan.isClosed {
                    Text("Fully paid. Congratulations!")
                } else {
                    Text("\(Int(loan.paidFraction * 100))% paid off")
                }
            }
            .font(.app(.footnote))
            .foregroundStyle(Theme.muted)
        }
        .cardStyle()
        .foregroundStyle(Theme.ink)
    }

    private var details: some View {
        VStack(spacing: 12) {
            row("Monthly payment", Money.format(loan.emi))
            if loan.type == .card && loan.creditLimit > 0 {
                Divider()
                row("Credit limit", Money.format(loan.creditLimit))
            }
            if loan.type != .card && loan.type != .chitty {
                Divider()
                row("Interest rate",
                    String(format: String(localized: "%.2f%% per year"), loan.interestRate))
            }
            Divider()
            row("Due day", String(localized: "\(loan.dueDay) of every month"))
            if !loan.isClosed {
                Divider()
                row("Next due", loan.nextDueDate.formatted(date: .abbreviated, time: .omitted))
            }
            Divider()
            row("Original amount", Money.format(loan.principal))
        }
        .cardStyle()
        .foregroundStyle(Theme.ink)
    }

    private func row(_ title: LocalizedStringKey, _ value: String) -> some View {
        HStack {
            Text(title).foregroundStyle(Theme.muted)
            Spacer()
            Text(value).font(.app(.body, .medium))
        }
    }
}
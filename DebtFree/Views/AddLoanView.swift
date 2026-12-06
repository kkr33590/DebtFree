import SwiftUI
import SwiftData

struct AddLoanView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var lender = ""
    @State private var type: LoanType = .personal
    @State private var principal = ""
    @State private var balance = ""
    @State private var emi = ""
    @State private var rate = ""
    @State private var dueDay = 5

    private var isValid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty
            && (Double(principal) ?? 0) > 0
            && (Double(emi) ?? 0) > 0
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Details") {
                    TextField("Loan name (e.g. Bike loan)", text: $name)
                    TextField("Bank / lender", text: $lender)
                    Picker("Type", selection: $type) {
                        ForEach(LoanType.allCases) { t in
                            Label(t.title, systemImage: t.icon).tag(t)
                        }
                    }
                }
                Section("Amounts (₹)") {
                    TextField("Total loan amount", text: $principal).keyboardType(.decimalPad)
                    TextField("Balance remaining (optional)", text: $balance).keyboardType(.decimalPad)
                    TextField("Monthly EMI", text: $emi).keyboardType(.decimalPad)
                    TextField("Interest rate % per year", text: $rate).keyboardType(.decimalPad)
                }
                Section {
                    Picker("EMI due on day", selection: $dueDay) {
                        ForEach(1...28, id: \.self) { Text("\($0)").tag($0) }
                    }
                } header: {
                    Text("Due date")
                } footer: {
                    Text("Days 1 to 28 are supported so the date is valid in every month.")
                }
            }
            .navigationTitle("Add Loan")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save).disabled(!isValid)
                }
            }
        }
    }

    private func save() {
        let total = Double(principal) ?? 0
        let loan = Loan(
            name: name.trimmingCharacters(in: .whitespaces),
            lender: lender.trimmingCharacters(in: .whitespaces),
            type: type,
            principal: total,
            balance: Double(balance) ?? total,
            emi: Double(emi) ?? 0,
            interestRate: Double(rate) ?? 0,
            dueDay: dueDay
        )
        context.insert(loan)
        dismiss()
    }
}
import SwiftUI
import SwiftData

struct AddLoanView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    let section: DebtSection

    @State private var name = ""
    @State private var lender = ""
    @State private var type: LoanType
    @State private var principal = ""
    @State private var balance = ""
    @State private var emi = ""
    @State private var rate = ""
    @State private var creditLimit = ""
    @State private var dueDay = 5

    init(section: DebtSection) {
        self.section = section
        _type = State(initialValue: section.types.first ?? .other)
    }

    private var isCard: Bool { type == .card }

    private var isValid: Bool {
        let hasName = !name.trimmingCharacters(in: .whitespaces).isEmpty
        let amountOK = isCard ? (Double(balance) ?? 0) > 0 : (Double(principal) ?? 0) > 0
        return hasName && amountOK && (Double(emi) ?? 0) > 0
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Details") {
                    TextField("Name (e.g. Bike loan)", text: $name)
                    TextField("Bank / lender", text: $lender)
                    if section.types.count > 1 {
                        Picker("Type", selection: $type) {
                            ForEach(section.types) { t in
                                Label(t.title, systemImage: t.icon).tag(t)
                            }
                        }
                    }
                }

                Section("Amounts (₹)") {
                    if isCard {
                        TextField("Credit limit", text: $creditLimit).keyboardType(.decimalPad)
                        TextField("Current bill", text: $balance).keyboardType(.decimalPad)
                        TextField("Minimum due", text: $emi).keyboardType(.decimalPad)
                    } else {
                        TextField("Total amount", text: $principal).keyboardType(.decimalPad)
                        TextField("Balance remaining (optional)", text: $balance).keyboardType(.decimalPad)
                        TextField("Monthly payment (EMI / installment)", text: $emi).keyboardType(.decimalPad)
                        TextField("Interest rate % per year (0 if none)", text: $rate).keyboardType(.decimalPad)
                    }
                }

                Section {
                    Picker("Due on day", selection: $dueDay) {
                        ForEach(1...28, id: \.self) { Text("\($0)").tag($0) }
                    }
                } header: {
                    Text("Due date")
                } footer: {
                    Text("Days 1 to 28 are supported so the date is valid in every month.")
                }
            }
            .navigationTitle(section.addTitle)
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
        let total = isCard ? (Double(balance) ?? 0) : (Double(principal) ?? 0)
        let loan = Loan(
            name: name.trimmingCharacters(in: .whitespaces),
            lender: lender.trimmingCharacters(in: .whitespaces),
            type: type,
            principal: total,
            balance: Double(balance) ?? total,
            emi: Double(emi) ?? 0,
            interestRate: isCard ? 0 : (Double(rate) ?? 0),
            dueDay: dueDay
        )
        loan.creditLimit = Double(creditLimit) ?? 0
        context.insert(loan)
        dismiss()
    }
}
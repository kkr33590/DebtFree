import SwiftUI
import SwiftData

struct EditLoanView: View {
    @Environment(\.dismiss) private var dismiss
    let loan: Loan

    @State private var name: String
    @State private var lender: String
    @State private var type: LoanType
    @State private var principal: String
    @State private var balance: String
    @State private var emi: String
    @State private var rate: String
    @State private var creditLimit: String
    @State private var dueDay: Int
    @State private var nextDue: Date

    init(loan: Loan) {
        self.loan = loan
        _name = State(initialValue: loan.name)
        _lender = State(initialValue: loan.lender)
        _type = State(initialValue: loan.type)
        _principal = State(initialValue: Self.text(loan.principal))
        _balance = State(initialValue: Self.text(loan.balance))
        _emi = State(initialValue: Self.text(loan.emi))
        _rate = State(initialValue: Self.text(loan.interestRate))
        _creditLimit = State(initialValue: loan.creditLimit > 0 ? Self.text(loan.creditLimit) : "")
        _dueDay = State(initialValue: loan.dueDay)
        _nextDue = State(initialValue: loan.nextDueDate)
    }

    private static func text(_ v: Double) -> String {
        v == v.rounded() ? String(Int(v)) : String(format: "%.2f", v)
    }

    private var isCard: Bool { type == .card }

    private var isValid: Bool {
        let hasName = !name.trimmingCharacters(in: .whitespaces).isEmpty
        let balanceOK = Double(balance) != nil
        let emiOK = (Double(emi) ?? 0) > 0
        let principalOK = isCard || (Double(principal) ?? 0) > 0
        return hasName && balanceOK && emiOK && principalOK
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Details") {
                    TextField("Name", text: $name)
                    TextField("Bank / lender", text: $lender)
                    Picker("Type", selection: $type) {
                        ForEach(LoanType.allCases) { t in
                            Label(t.title, systemImage: t.icon).tag(t)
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
                        TextField("Balance remaining", text: $balance).keyboardType(.decimalPad)
                        TextField("Monthly payment", text: $emi).keyboardType(.decimalPad)
                        TextField("Interest rate % per year", text: $rate).keyboardType(.decimalPad)
                    }
                }

                Section {
                    Picker("Due on day", selection: $dueDay) {
                        ForEach(1...28, id: \.self) { Text("\($0)").tag($0) }
                    }
                    DatePicker("Next payment month", selection: $nextDue, displayedComponents: .date)
                } header: {
                    Text("Due date")
                } footer: {
                    Text("Pick the month of the next payment. The day always follows \"Due on day\".")
                }
            }
            .navigationTitle("Edit")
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
        let bal = max(0, Double(balance) ?? 0)

        loan.name = name.trimmingCharacters(in: .whitespaces)
        loan.lender = lender.trimmingCharacters(in: .whitespaces)
        loan.typeRaw = type.rawValue
        loan.balance = bal
        loan.principal = isCard ? bal : (Double(principal) ?? loan.principal)
        loan.emi = Double(emi) ?? loan.emi
        loan.interestRate = isCard ? 0 : (Double(rate) ?? 0)
        loan.creditLimit = Double(creditLimit) ?? 0
        loan.dueDay = dueDay

        let cal = Calendar.current
        var comps = cal.dateComponents([.year, .month], from: nextDue)
        comps.day = dueDay
        loan.nextDueDate = cal.date(from: comps) ?? nextDue

        // A closed loan can be reopened by raising its balance.
        loan.isClosed = bal <= 0.5

        dismiss()
    }
}
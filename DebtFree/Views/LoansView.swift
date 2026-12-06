import SwiftUI
import SwiftData

struct LoansView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Loan.nextDueDate) private var loans: [Loan]
    @State private var showAdd = false

    var body: some View {
        NavigationStack {
            Group {
                if loans.isEmpty {
                    ContentUnavailableView(
                        "No loans yet",
                        systemImage: "banknote",
                        description: Text("Tap + to add your first loan or EMI.")
                    )
                } else {
                    List {
                        ForEach(loans) { loan in
                            NavigationLink(value: loan) {
                                LoanRowView(loan: loan)
                            }
                        }
                        .onDelete(perform: delete)
                    }
                }
            }
            .navigationTitle("Loans")
            .navigationDestination(for: Loan.self) { LoanDetailView(loan: $0) }
            .toolbar {
                Button { showAdd = true } label: { Image(systemName: "plus") }
            }
            .sheet(isPresented: $showAdd) { AddLoanView() }
        }
    }

    private func delete(at offsets: IndexSet) {
        for index in offsets { context.delete(loans[index]) }
    }
}
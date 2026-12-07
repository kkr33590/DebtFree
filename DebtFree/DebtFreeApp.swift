import SwiftUI
import SwiftData

@main
struct DebtFreeApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: [Loan.self, MoneyEntry.self])
    }
}
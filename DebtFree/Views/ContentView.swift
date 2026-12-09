import SwiftUI
import SwiftData

struct ContentView: View {
    @Query(filter: #Predicate<Loan> { $0.isClosed == false })
    private var loans: [Loan]

    private var signature: String {
        loans.map { "\($0.id)-\($0.nextDueDate.timeIntervalSince1970)-\($0.emi)" }
            .joined(separator: "|")
    }

    var body: some View {
        MainView()
            .auroraGlow()
            .tint(Theme.brand)
            .preferredColorScheme(.dark)
            .environment(\.font, Font.app(.body))
            .task(id: signature) {
                await NotificationManager.requestAuthorization()
                await NotificationManager.reschedule(for: loans)
            }
    }
}
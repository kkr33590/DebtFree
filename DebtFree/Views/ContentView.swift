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
        TabView {
            DashboardView()
                .tabItem { Label("Home", systemImage: "house.fill") }
            LoansView()
                .tabItem { Label("Loans", systemImage: "list.bullet.rectangle.fill") }
            CalendarView()
                .tabItem { Label("Calendar", systemImage: "calendar") }
        }
        .tint(Theme.brand)
        .task(id: signature) {
            await NotificationManager.requestAuthorization()
            await NotificationManager.reschedule(for: loans)
        }
    }
}
import Foundation
import UserNotifications

enum NotificationManager {
    static func requestAuthorization() async {
        _ = try? await UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound, .badge])
    }

    /// Clears old reminders and schedules new ones (day before + due day, 9:00 AM).
    @MainActor
    static func reschedule(for loans: [Loan]) async {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()

        for loan in loans where !loan.isClosed {
            let amount = Money.format(loan.emi)
            schedule(center, id: "\(loan.id)-today",
                     title: String(localized: "EMI due today"),
                     body: "\(loan.name): \(amount)",
                     dueDate: loan.nextDueDate, daysBefore: 0)
            schedule(center, id: "\(loan.id)-tomorrow",
                     title: String(localized: "EMI due tomorrow"),
                     body: "\(loan.name): \(amount)",
                     dueDate: loan.nextDueDate, daysBefore: 1)
        }
    }

    private static func schedule(_ center: UNUserNotificationCenter, id: String,
                                 title: String, body: String,
                                 dueDate: Date, daysBefore: Int) {
        let cal = Calendar.current
        guard let target = cal.date(byAdding: .day, value: -daysBefore, to: dueDate) else { return }
        var comps = cal.dateComponents([.year, .month, .day], from: target)
        comps.hour = 9
        comps.minute = 0
        guard let fireDate = cal.date(from: comps), fireDate > Date() else { return }

        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }
}
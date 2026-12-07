import Foundation
import SwiftData

@Model
final class MoneyEntry {
    var id: UUID = UUID()
    var person: String
    var amount: Double
    /// true = I lent the money, false = I borrowed it
    var isLent: Bool
    var note: String = ""
    var date: Date = Date()
    var dueDate: Date?
    var isSettled: Bool = false
    var settledDate: Date?

    init(person: String, amount: Double, isLent: Bool,
         note: String = "", dueDate: Date? = nil) {
        self.person = person
        self.amount = amount
        self.isLent = isLent
        self.note = note
        self.dueDate = dueDate
    }
}
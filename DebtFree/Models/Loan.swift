import Foundation
import SwiftData
import SwiftUI

enum LoanType: String, CaseIterable, Identifiable {
    case home, vehicle, personal, education, gold, card, chitty, payLater, other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: return String(localized: "Home loan")
        case .vehicle: return String(localized: "Vehicle loan")
        case .personal: return String(localized: "Personal loan")
        case .education: return String(localized: "Education loan")
        case .gold: return String(localized: "Gold loan")
        case .card: return String(localized: "Credit card")
        case .chitty: return String(localized: "Chitty / Kuri")
        case .payLater: return String(localized: "Pay Later")
        case .other: return String(localized: "Other")
        }
    }

    var icon: String {
        switch self {
        case .home: return "house.fill"
        case .vehicle: return "car.fill"
        case .personal: return "person.fill"
        case .education: return "graduationcap.fill"
        case .gold: return "star.circle.fill"
        case .card: return "creditcard.fill"
        case .chitty: return "person.3.fill"
        case .payLater: return "bag.fill"
        case .other: return "banknote.fill"
        }
    }

    var color: Color {
        switch self {
        case .home: return .indigo
        case .vehicle: return .blue
        case .personal: return .purple
        case .education: return .teal
        case .gold: return .orange
        case .card: return .pink
        case .chitty: return .green
        case .payLater: return .cyan
        case .other: return .gray
        }
    }
}

@Model
final class Loan {
    var id: UUID = UUID()
    var name: String
    var lender: String
    var typeRaw: String
    var principal: Double
    var balance: Double
    var emi: Double
    var interestRate: Double
    var dueDay: Int
    var nextDueDate: Date
    var isClosed: Bool = false
    var createdAt: Date = Date()
    var lastPaidDate: Date?
    var creditLimit: Double = 0

    init(name: String, lender: String, type: LoanType, principal: Double,
         balance: Double, emi: Double, interestRate: Double, dueDay: Int) {
        self.name = name
        self.lender = lender
        self.typeRaw = type.rawValue
        self.principal = principal
        self.balance = balance
        self.emi = emi
        self.interestRate = interestRate
        self.dueDay = dueDay
        self.nextDueDate = Loan.firstDueDate(dueDay: dueDay)
    }

    var type: LoanType {
        LoanType(rawValue: typeRaw) ?? .other
    }

    var isOverdue: Bool {
        !isClosed && nextDueDate < Calendar.current.startOfDay(for: Date())
    }

    var paidFraction: Double {
        guard principal > 0 else { return 0 }
        return max(0, min(1, 1 - balance / principal))
    }

    /// Estimated number of EMIs left.
    var monthsLeft: Int? {
        guard emi > 0, balance > 0 else { return nil }
        let r = interestRate / 1200
        if r == 0 { return Int(ceil(balance / emi)) }
        let x = 1 - balance * r / emi
        guard x > 0 else { return nil }
        return Int(ceil(-log(x) / log(1 + r)))
    }

    /// First due date: this month's due day if it is still ahead, otherwise next month.
    static func firstDueDate(dueDay: Int, from now: Date = Date()) -> Date {
        let cal = Calendar.current
        let today = cal.startOfDay(for: now)
        var comps = cal.dateComponents([.year, .month], from: today)
        comps.day = dueDay
        let thisMonth = cal.date(from: comps) ?? today
        if thisMonth >= today { return thisMonth }
        return cal.date(byAdding: .month, value: 1, to: thisMonth) ?? thisMonth
    }

    /// Reduces the balance by the principal part of one EMI and moves the due date forward.
    func markPaid() {
        lastPaidDate = Date()
        let monthlyInterest = balance * interestRate / 1200
        let principalPart = max(0, min(balance, emi - monthlyInterest))
        balance -= principalPart
        if balance <= 0.5 {
            balance = 0
            isClosed = true
        } else {
            nextDueDate = Calendar.current.date(byAdding: .month, value: 1, to: nextDueDate) ?? nextDueDate
        }
    }
}
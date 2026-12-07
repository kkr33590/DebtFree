import SwiftUI

struct EMICalculatorView: View {
    @State private var amount = "1000000"
    @State private var rate = "9"
    @State private var tenure = "10"
    @State private var inYears = true

    private var principal: Double { Double(amount) ?? 0 }

    private var months: Int {
        let t = Int(Double(tenure) ?? 0)
        return inYears ? t * 12 : t
    }

    private var emi: Double {
        let n = Double(months)
        guard principal > 0, n > 0 else { return 0 }
        let r = (Double(rate) ?? 0) / 1200
        if r == 0 { return principal / n }
        let f = pow(1 + r, n)
        return principal * r * f / (f - 1)
    }

    private var totalPayment: Double { emi * Double(months) }
    private var totalInterest: Double { max(0, totalPayment - principal) }

    private var principalShare: Double {
        totalPayment > 0 ? min(1, principal / totalPayment) : 0
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("EMI\nCalculator")
                    .font(.system(size: 34, weight: .light, design: .rounded))
                    .foregroundStyle(Theme.ink)
                inputs
                result
            }
            .padding(.horizontal)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Theme.background)
    }

    private var inputs: some View {
        VStack(alignment: .leading, spacing: 14) {
            field("Loan amount (₹)", text: $amount)
            field("Interest rate (% per year)", text: $rate)
            field(inYears ? "Tenure (years)" : "Tenure (months)", text: $tenure)
            Picker("Tenure in", selection: $inYears) {
                Text("Years").tag(true)
                Text("Months").tag(false)
            }
            .pickerStyle(.segmented)
        }
        .cardStyle()
        .foregroundStyle(Theme.ink)
    }

    private func field(_ title: LocalizedStringKey, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.subheadline).foregroundStyle(Theme.muted)
            TextField("0", text: text)
                .keyboardType(.decimalPad)
                .padding(12)
                .background(Theme.field,
                            in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(Theme.border, lineWidth: 0.75))
        }
    }

    private var result: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Monthly EMI")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.8))
            Text(Money.format(emi))
                .font(.system(size: 38, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.25))
                    Capsule().fill(.white)
                        .frame(width: geo.size.width * principalShare)
                }
            }
            .frame(height: 8)

            HStack {
                summary("Principal", Money.format(principal))
                summary("Interest", Money.format(totalInterest))
                summary("Total", Money.format(totalPayment))
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.gradient, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    private func summary(_ title: LocalizedStringKey, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.caption).foregroundStyle(.white.opacity(0.75))
            Text(value)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
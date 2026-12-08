import SwiftUI

struct EMICalculatorView: View {
    private enum Field: Hashable { case amount, rate, tenure }

    @State private var amount = "1000000"
    @State private var rate = "9"
    @State private var tenure = "10"
    @State private var inYears = true
    @FocusState private var focus: Field?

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
            VStack(alignment: .leading, spacing: 12) {
                Text("EMI\nCalculator")
                    .font(.appSize(24, .light, rounded: true))
                    .foregroundStyle(Theme.ink)
                inputs
                result
            }
            .padding(.horizontal, 14)
            .padding(.top, 4)
            .padding(.bottom, 16)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Theme.background)
    }

    private var inputs: some View {
        VStack(alignment: .leading, spacing: 10) {
            field("Loan amount (₹)", text: $amount, id: .amount)
            field("Interest rate (% per year)", text: $rate, id: .rate)
            field(inYears ? "Tenure (years)" : "Tenure (months)", text: $tenure, id: .tenure)
            Picker("Tenure in", selection: $inYears) {
                Text("Years").tag(true)
                Text("Months").tag(false)
            }
            .pickerStyle(.segmented)
        }
        .cardStyle()
        .foregroundStyle(Theme.ink)
    }

    private func field(_ title: LocalizedStringKey, text: Binding<String>, id: Field) -> some View {
        let shape = RoundedRectangle(cornerRadius: 11, style: .continuous)
        return VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.app(.subheadline)).foregroundStyle(Theme.muted)
            TextField("0", text: text)
                .keyboardType(.decimalPad)
                .focused($focus, equals: id)
                .padding(9)
                .background(Theme.field, in: shape)
                .overlay(shape.strokeBorder(Theme.border, lineWidth: 0.75))
                .borderBeam(shape, active: focus == id)
        }
    }

    private var result: some View {
        let shape = RoundedRectangle(cornerRadius: 20, style: .continuous)
        return VStack(alignment: .leading, spacing: 10) {
            Text("Monthly EMI")
                .font(.app(.subheadline))
                .foregroundStyle(.white.opacity(0.8))
            Text(Money.format(emi))
                .font(.appSize(30, .semibold, rounded: true))
                .foregroundStyle(.white)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.25))
                    Capsule().fill(.white)
                        .frame(width: geo.size.width * principalShare)
                }
            }
            .frame(height: 6)

            HStack {
                summary("Principal", Money.format(principal))
                summary("Interest", Money.format(totalInterest))
                summary("Total", Money.format(totalPayment))
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.gradient, in: shape)
        .borderBeam(shape)
    }

    private func summary(_ title: LocalizedStringKey, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title).font(.app(.caption)).foregroundStyle(.white.opacity(0.75))
            Text(value)
                .font(.app(.subheadline, .semibold))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
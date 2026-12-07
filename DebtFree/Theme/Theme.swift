import SwiftUI
import UIKit

extension Color {
    static func dynamic(light: Color, dark: Color) -> Color {
        Color(UIColor { $0.userInterfaceStyle == .dark ? UIColor(dark) : UIColor(light) })
    }
}

enum Keyboard {
    static func dismiss() {
        UIApplication.shared.sendAction(
            #selector(UIResponder.resignFirstResponder),
            to: nil, from: nil, for: nil)
    }
}

enum Money {
    private static let formatter: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.locale = Locale(identifier: "en_IN")
        f.currencySymbol = "₹"
        f.maximumFractionDigits = 0
        return f
    }()

    static func format(_ value: Double) -> String {
        formatter.string(from: NSNumber(value: value)) ?? "₹\(Int(value))"
    }

    static func compact(_ v: Double) -> String {
        if v >= 10_000_000 { return "₹" + String(format: "%.1fCr", v / 10_000_000) }
        if v >= 100_000 { return "₹" + String(format: "%.0fL", v / 100_000) }
        if v >= 1_000 { return "₹" + String(format: "%.0fK", v / 1_000) }
        return "₹\(Int(v))"
    }
}

enum Theme {
    static let brand = Color.dynamic(
        light: Color(red: 0.06, green: 0.36, blue: 0.21),
        dark: Color(red: 0.20, green: 0.62, blue: 0.38))
    static let accent = Color(red: 0.18, green: 0.76, blue: 0.45)
    static let gold = Color(red: 0.96, green: 0.72, blue: 0.20)
    static let purple = Color(red: 0.49, green: 0.34, blue: 0.76)
    static let orange = Color(red: 0.93, green: 0.50, blue: 0.22)

    static let ink = Color.dynamic(
        light: Color(red: 0.07, green: 0.15, blue: 0.10),
        dark: Color(red: 0.93, green: 0.97, blue: 0.94))
    static let muted = Color.dynamic(
        light: Color(red: 0.30, green: 0.42, blue: 0.34),
        dark: Color(red: 0.65, green: 0.75, blue: 0.69))

    static let card = Color.dynamic(light: Color.white.opacity(0.88),
                                    dark: Color.white.opacity(0.07))
    static let border = Color.dynamic(light: Color(red: 0.78, green: 0.90, blue: 0.82),
                                      dark: Color.white.opacity(0.10))
    static let field = Color.dynamic(light: Color.white,
                                     dark: Color.white.opacity(0.12))

    static let gradient = LinearGradient(
        colors: [brand, Color(red: 0.04, green: 0.28, blue: 0.16)],
        startPoint: .topLeading, endPoint: .bottomTrailing)

    static let background = LinearGradient(
        colors: [
            Color.dynamic(light: Color(red: 0.84, green: 0.94, blue: 0.88),
                          dark: Color(red: 0.03, green: 0.10, blue: 0.07)),
            Color.dynamic(light: Color(red: 0.94, green: 0.94, blue: 0.89),
                          dark: Color(red: 0.05, green: 0.07, blue: 0.06))
        ],
        startPoint: .topLeading, endPoint: .bottomTrailing)
}

extension View {
    /// Light and fast card: solid fill and a thin border. No glass and no blur shadow,
    /// so long lists scroll smoothly.
    func cardStyle() -> some View {
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        return self
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card, in: shape)
            .overlay(shape.strokeBorder(Theme.border, lineWidth: 0.75))
    }
}

struct Chip: View {
    let text: String
    let color: Color

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 8, style: .continuous)
        Text(text)
            .font(.caption.weight(.medium))
            .foregroundStyle(color)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(color.opacity(0.15), in: shape)
    }
}

struct SoftButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        configuration.label
            .font(.subheadline.weight(.medium))
            .foregroundStyle(Theme.ink)
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background(Theme.field, in: shape)
            .overlay(shape.strokeBorder(Theme.border, lineWidth: 0.75))
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}
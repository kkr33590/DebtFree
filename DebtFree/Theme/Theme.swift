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

// MARK: - Fonts

/// All fonts of the app are decided here.
/// Heavy text (headings, amounts, buttons) uses Product Sans Bold, or Bold Italic if
/// that is the only file installed. Normal text uses Product Sans Regular if installed,
/// otherwise the system font.
enum AppFont {
    /// true = every text in the app uses Bold Italic.
    static let forceBoldItalic = false

    /// Size knob for the whole app. 1.0 = normal, 0.8 = compact, 0.75 = smaller still.
    static let scale: CGFloat = 0.8

    /// Texts are never made smaller than this, so they stay readable.
    static let minimumSize: CGFloat = 10

    static func scaled(_ size: CGFloat) -> CGFloat {
        let value = (size * scale * 2).rounded() / 2
        return min(size, max(minimumSize, value))
    }

    private static func installed(_ names: [String]) -> String? {
        names.first { UIFont(name: $0, size: 12) != nil }
    }

    private static let regularName = installed(["ProductSans-Regular", "Product Sans Regular"])
    private static let boldName = installed(["ProductSans-Bold", "Product Sans Bold"])
    private static let boldItalicName = installed(["ProductSans-BoldItalic", "Product Sans Bold Italic"])

    static func name(for weight: Font.Weight) -> String? {
        if forceBoldItalic { return boldItalicName }
        switch weight {
        case .semibold, .bold, .heavy, .black:
            return boldName ?? boldItalicName
        default:
            return regularName
        }
    }

    static func baseSize(_ style: Font.TextStyle) -> CGFloat {
        switch style {
        case .largeTitle: return 34
        case .title: return 28
        case .title2: return 22
        case .title3: return 20
        case .headline: return 17
        case .body: return 17
        case .callout: return 16
        case .subheadline: return 15
        case .footnote: return 13
        case .caption: return 12
        case .caption2: return 11
        default: return 17
        }
    }
}

extension Font {
    /// Text-style font. Size = style size x AppFont.scale.
    static func app(_ style: Font.TextStyle, _ weight: Font.Weight? = nil) -> Font {
        let w: Font.Weight = weight ?? (style == .headline ? Font.Weight.semibold : Font.Weight.regular)
        let size = AppFont.scaled(AppFont.baseSize(style))
        if let name = AppFont.name(for: w) {
            return Font.custom(name, size: size, relativeTo: style)
        }
        return Font.system(size: size, weight: w)
    }

    /// Fixed-size font for big titles and amounts. Size = size x AppFont.scale.
    static func appSize(_ size: CGFloat, _ weight: Font.Weight = .regular, rounded: Bool = false) -> Font {
        let scaled = AppFont.scaled(size)
        if let name = AppFont.name(for: weight) {
            return Font.custom(name, size: scaled)
        }
        return Font.system(size: scaled, weight: weight, design: rounded ? .rounded : .default)
    }
}

// MARK: - Money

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

// MARK: - Colors (green glow theme, light and dark)

enum Theme {
    static let brand = Color.dynamic(
        light: Color(red: 0.06, green: 0.36, blue: 0.21),
        dark: Color(red: 0.20, green: 0.62, blue: 0.38))
    static let accent = Color(red: 0.18, green: 0.76, blue: 0.45)
    static let gold = Color(red: 0.96, green: 0.72, blue: 0.20)
    static let purple = Color(red: 0.55, green: 0.38, blue: 0.85)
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

    /// Color of the soft halo around cards (a little calmer in light mode).
    static let glow = Color.dynamic(
        light: Color(red: 0.18, green: 0.76, blue: 0.45).opacity(0.75),
        dark: Color(red: 0.18, green: 0.76, blue: 0.45))

    /// Glowing edge: green, then mint, then a small touch of gold.
    static let edge = LinearGradient(
        colors: [
            Color(red: 0.18, green: 0.76, blue: 0.45).opacity(0.90),
            Color(red: 0.45, green: 0.95, blue: 0.70).opacity(0.40),
            Color(red: 0.96, green: 0.72, blue: 0.20).opacity(0.50)
        ],
        startPoint: .topLeading, endPoint: .bottomTrailing)

    /// Fill for hero cards, buttons and selected pills: bright green sheen into deep green.
    static let gradient = LinearGradient(
        colors: [
            Color.dynamic(light: Color(red: 0.12, green: 0.58, blue: 0.36),
                          dark: Color(red: 0.25, green: 0.78, blue: 0.52)),
            brand,
            Color(red: 0.04, green: 0.28, blue: 0.16)
        ],
        startPoint: .topLeading, endPoint: .bottomTrailing)

    /// Soft green glow coming from the top, fading into the base color.
    static let background = RadialGradient(
        colors: [
            Color.dynamic(light: Color(red: 0.70, green: 0.93, blue: 0.80),
                          dark: Color(red: 0.07, green: 0.30, blue: 0.18)),
            Color.dynamic(light: Color(red: 0.86, green: 0.95, blue: 0.90),
                          dark: Color(red: 0.03, green: 0.11, blue: 0.07)),
            Color.dynamic(light: Color(red: 0.94, green: 0.94, blue: 0.89),
                          dark: Color(red: 0.02, green: 0.06, blue: 0.04))
        ],
        center: .top,
        startRadius: 0,
        endRadius: 720)
}

// MARK: - Components

extension View {
    /// Compact glow card: soft fill, a halo made of thin layered borders (no blur and no
    /// shadow, so scrolling stays smooth) and a bright gradient edge.
    func cardStyle() -> some View {
        let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
        return self
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card, in: shape)
            .overlay(shape.stroke(Theme.glow.opacity(0.05), lineWidth: 8))
            .overlay(shape.stroke(Theme.glow.opacity(0.10), lineWidth: 4))
            .overlay(shape.strokeBorder(Theme.edge, lineWidth: 0.9))
    }
}

struct Chip: View {
    let text: String
    let color: Color

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 6, style: .continuous)
        Text(text)
            .font(.app(.caption, .medium))
            .foregroundStyle(color)
            .padding(.horizontal, 7)
            .padding(.vertical, 2)
            .background(color.opacity(0.15), in: shape)
            .overlay(shape.strokeBorder(color.opacity(0.30), lineWidth: 0.5))
    }
}

struct SoftButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: 9, style: .continuous)
        configuration.label
            .font(.app(.subheadline, .medium))
            .foregroundStyle(Theme.ink)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Theme.field, in: shape)
            .overlay(shape.strokeBorder(Theme.border, lineWidth: 0.75))
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}
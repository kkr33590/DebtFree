import SwiftUI
import UIKit

extension Color {
    static func dynamic(light: Color, dark: Color) -> Color {
        Color(UIColor { $0.userInterfaceStyle == .dark ? UIColor(dark) : UIColor(light) })
    }

    /// Color from a hex number, for example Color(auroraHex: 0x22C55E).
    init(auroraHex hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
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

// MARK: - Colors (Aurora design language, in green)
//
// AuroraKit's AuroraTheme has 7 colors: background, surface, primary, secondary,
// accent, text, muted. Here is the same idea as a green theme. Change a hex number
// and the whole app changes.

enum Theme {
    // Aurora theme colors
    static let base = Color(auroraHex: 0x06130D)        // background
    static let surface = Color(auroraHex: 0x112219)
    static let brand = Color(auroraHex: 0x22C55E)       // primary
    static let teal = Color(auroraHex: 0x14B8A6)        // secondary
    static let accent = Color(auroraHex: 0x34D399)
    static let ink = Color.white                        // text
    static let muted = Color(auroraHex: 0x8DA699)

    // Extra colors for charts and chips
    static let gold = Color(red: 0.96, green: 0.72, blue: 0.20)
    static let purple = Color(red: 0.62, green: 0.45, blue: 1.00)
    static let orange = Color(red: 0.98, green: 0.55, blue: 0.25)

    // Glass-like surfaces, like AuroraGlassCard
    static let card = Color.white.opacity(0.05)
    static let field = Color.white.opacity(0.08)
    static let border = Color.white.opacity(0.12)

    /// Color of soft halos.
    static let glow = brand

    /// Thin light edge for cards, like the AuroraGlassCard border.
    static let edge = LinearGradient(
        colors: [Color.white.opacity(0.22), Color.white.opacity(0.07)],
        startPoint: .topLeading, endPoint: .bottomTrailing)

    /// Like AuroraButton: primary to secondary, left to right.
    static let gradient = LinearGradient(
        colors: [brand, teal],
        startPoint: .leading, endPoint: .trailing)

    static let background = base
}

// MARK: - Components

extension View {
    /// Light card for lists: faint fill and a thin edge. No blur, so scrolling stays smooth.
    func cardStyle() -> some View {
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        return self
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card, in: shape)
            .overlay(shape.strokeBorder(Theme.edge, lineWidth: 1))
    }

    /// Real glass card, like AuroraGlassCard. Use it only for one or two big cards.
    func glassCardStyle(cornerRadius: CGFloat = 22) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        return self
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.ultraThinMaterial, in: shape)
            .background(Color.white.opacity(0.035), in: shape)
            .overlay(shape.strokeBorder(Color.white.opacity(0.12), lineWidth: 1))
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
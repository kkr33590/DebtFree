import SwiftUI

enum AppScreen: String, CaseIterable, Identifiable {
    case dashboard, calendar, plan, calculator
    case loans, cards, chitty, payLater, lent, backup

    var id: String { rawValue }

    static let top: [AppScreen] = [.dashboard, .calendar, .plan, .calculator]
    static let bottom: [AppScreen] = [.loans, .cards, .chitty, .payLater, .lent, .backup]

    var title: String {
        switch self {
        case .dashboard: return "Dashboard"
        case .calendar: return "Calendar"
        case .plan: return "Debt-Free Plan"
        case .calculator: return "EMI Calculator"
        case .loans: return "Loans & EMIs"
        case .cards: return "Credit Cards"
        case .chitty: return "Chitty & Kuri"
        case .payLater: return "Pay Later"
        case .lent: return "Lent & Borrowed"
        case .backup: return "Backup"
        }
    }

    var icon: String {
        switch self {
        case .dashboard: return "square.grid.2x2"
        case .calendar: return "calendar"
        case .plan: return "chart.line.downtrend.xyaxis"
        case .calculator: return "plusminus"
        case .loans: return "building.columns"
        case .cards: return "creditcard"
        case .chitty: return "indianrupeesign.circle"
        case .payLater: return "bag"
        case .lent: return "person.2"
        case .backup: return "arrow.down.to.line"
        }
    }
}

struct MainView: View {
    @State private var screen: AppScreen = .dashboard

    var body: some View {
        VStack(spacing: 0) {
            header
            topTabs
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(Theme.background.ignoresSafeArea())
        .safeAreaInset(edge: .bottom) {
            bottomBar
                .padding(.horizontal, 12)
                .padding(.bottom, 4)
        }
    }

    // MARK: Header

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Debt-Free")
                    .font(.system(size: 22, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.ink)
                Text(Date().formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).year()))
                    .font(.footnote)
                    .foregroundStyle(Theme.muted)
            }
            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 10)
    }

    // MARK: Top tabs

    private var topTabs: some View {
        HStack(spacing: 4) {
            ForEach(AppScreen.top) { item in
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) { screen = item }
                } label: {
                    Text(item.title)
                        .font(.footnote.weight(.medium))
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)
                        .foregroundStyle(screen == item ? Color.white : Theme.ink)
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .padding(.horizontal, 4)
                        .background(screen == item ? Theme.brand : Color.clear,
                                    in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(Color.dynamic(light: Color.white.opacity(0.85), dark: Color.white.opacity(0.08)),
                    in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .padding(.horizontal, 16)
        .padding(.bottom, 6)
    }

    // MARK: Content

    @ViewBuilder
    private var content: some View {
        switch screen {
        case .dashboard:
            DashboardView()
        case .calendar:
            CalendarView()
        case .plan:
            ComingSoonView(title: "Debt-Free Plan",
                           icon: "chart.line.downtrend.xyaxis",
                           message: "Your month-by-month plan to become debt-free is coming in the next step.")
        case .calculator:
            EMICalculatorView()
        case .loans:
            LoansView(section: .loans)
        case .cards:
            LoansView(section: .cards)
        case .chitty:
            LoansView(section: .chitty)
        case .payLater:
            LoansView(section: .payLater)
        case .lent:
            ComingSoonView(title: "Lent & Borrowed",
                           icon: "person.2",
                           message: "Track money you lent to people or borrowed from them. Coming in the next step.")
        case .backup:
            ComingSoonView(title: "Backup",
                           icon: "arrow.down.to.line",
                           message: "Export and restore your data. Coming in the next step.")
        }
    }

    // MARK: Bottom bar

    private var bottomBar: some View {
        HStack(spacing: 0) {
            ForEach(AppScreen.bottom) { item in
                Button {
                    screen = item
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: item.icon)
                            .font(.system(size: 20))
                        Text(item.title)
                            .font(.system(size: 10, weight: .medium))
                            .multilineTextAlignment(.center)
                            .lineLimit(2)
                            .minimumScaleFactor(0.8)
                    }
                    .foregroundStyle(screen == item ? Color.white : Theme.muted)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .padding(.vertical, 4)
                    .background(screen == item ? Theme.brand : Color.clear,
                                in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(6)
        .glassBar()
    }
}

private extension View {
    /// Liquid Glass on iOS 26+, frosted material on older iOS.
    @ViewBuilder
    func glassBar() -> some View {
        let shape = RoundedRectangle(cornerRadius: 28, style: .continuous)
        if #available(iOS 26.0, *) {
            self.glassEffect(.regular, in: shape)
        } else {
            self
                .background(.ultraThinMaterial, in: shape)
                .overlay(shape.stroke(Theme.border))
        }
    }
}

struct ComingSoonView: View {
    let title: String
    let icon: String
    let message: String

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.system(size: 40))
                    .foregroundStyle(Theme.brand)
                Text(title)
                    .font(.title2.weight(.medium))
                Text(message)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Theme.muted)
            }
            .frame(maxWidth: .infinity)
            .cardStyle()
            .foregroundStyle(Theme.ink)
            .padding()
        }
        .background(Theme.background)
    }
}
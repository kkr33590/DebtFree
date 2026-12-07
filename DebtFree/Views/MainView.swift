import SwiftUI

enum AppScreen: String, CaseIterable, Identifiable {
    case dashboard, calendar, plan, calculator
    case loans, cards, chitty, payLater, lent, backup

    var id: String { rawValue }

    static let top: [AppScreen] = [.dashboard, .calendar, .plan, .calculator]
    static let bottom: [AppScreen] = [.loans, .cards, .chitty, .payLater, .lent, .backup]

    var title: String {
        switch self {
        case .dashboard: return String(localized: "Dashboard")
        case .calendar: return String(localized: "Calendar")
        case .plan: return String(localized: "Debt-Free Plan")
        case .calculator: return String(localized: "EMI Calculator")
        case .loans: return String(localized: "Loans & EMIs")
        case .cards: return String(localized: "Credit Cards")
        case .chitty: return String(localized: "Chitty & Kuri")
        case .payLater: return String(localized: "Pay Later")
        case .lent: return String(localized: "Lent & Borrowed")
        case .backup: return String(localized: "Backup")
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

private enum AppLanguage {
    /// The language the app was opened with.
    static var isMalayalam: Bool {
        Bundle.main.preferredLocalizations.first == "ml"
    }

    /// Takes effect the next time the app is opened.
    static func set(malayalam: Bool) {
        UserDefaults.standard.set(malayalam ? ["ml"] : ["en"], forKey: "AppleLanguages")
    }
}

struct MainView: View {
    @State private var screen: AppScreen = .dashboard
    /// Screens opened at least once. They stay alive, so switching back is instant.
    @State private var visited: Set<AppScreen> = [.dashboard]
    @State private var chosenMalayalam: Bool = AppLanguage.isMalayalam
    @State private var showRestartAlert = false

    @Namespace private var topNS
    @Namespace private var bottomNS

    private let todayText = Date().formatted(
        .dateTime.weekday(.abbreviated).day().month(.abbreviated).year())

    var body: some View {
        VStack(spacing: 0) {
            header
            topTabs
            screens
        }
        .background(Theme.background.ignoresSafeArea())
        .safeAreaInset(edge: .bottom) {
            bottomBar
                .padding(.horizontal, 12)
                .padding(.bottom, 4)
        }
        .sensoryFeedback(.selection, trigger: screen)
        .alert("Language / ഭാഷ", isPresented: $showRestartAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(verbatim: "Close the app completely (swipe it up in the app switcher) and open it again to apply the language.\n\nഭാഷ മാറാൻ ആപ്പ് പൂർണ്ണമായി അടച്ച് (App Switcher-ൽ മുകളിലേക്ക് സ്വൈപ്പ് ചെയ്ത്) വീണ്ടും തുറക്കുക.")
        }
    }

    private func select(_ item: AppScreen) {
        guard item != screen else { return }
        Keyboard.dismiss()
        visited.insert(item)
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
            screen = item
        }
    }

    private func setLanguage(malayalam: Bool) {
        guard chosenMalayalam != malayalam else { return }
        chosenMalayalam = malayalam
        AppLanguage.set(malayalam: malayalam)
        showRestartAlert = true
    }

    // MARK: Header

    private var header: some View {
        HStack(spacing: 12) {
            Image(systemName: "indianrupeesign")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(Theme.gradient,
                            in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text("Debt-Free")
                    .font(.system(size: 20, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.ink)
                Text(todayText)
                    .font(.footnote)
                    .foregroundStyle(Theme.muted)
            }
            Spacer()
            languageToggle
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 10)
    }

    private var languageToggle: some View {
        HStack(spacing: 2) {
            languageButton("EN", selected: !chosenMalayalam) { setLanguage(malayalam: false) }
            languageButton("മല", selected: chosenMalayalam) { setLanguage(malayalam: true) }
        }
        .padding(3)
        .background(Theme.card, in: Capsule())
        .overlay(Capsule().strokeBorder(Theme.border, lineWidth: 0.75))
    }

    private func languageButton(_ title: String, selected: Bool,
                                action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(verbatim: title)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(selected ? Color.white : Theme.ink)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(selected ? Theme.brand : Color.clear, in: Capsule())
        }
        .buttonStyle(.plain)
    }

    // MARK: Top tabs

    private var topTabs: some View {
        HStack(spacing: 4) {
            ForEach(AppScreen.top) { item in
                Button {
                    select(item)
                } label: {
                    Text(item.title)
                        .font(.footnote.weight(.medium))
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)
                        .foregroundStyle(screen == item ? Color.white : Theme.ink)
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .padding(.horizontal, 4)
                        .background {
                            if screen == item {
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(Theme.brand)
                                    .matchedGeometryEffect(id: "topPill", in: topNS)
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
            .strokeBorder(Theme.border, lineWidth: 0.75))
        .padding(.horizontal, 16)
        .padding(.bottom, 6)
    }

    // MARK: Screens

    private var screens: some View {
        ZStack {
            ForEach(AppScreen.allCases) { item in
                if visited.contains(item) {
                    screenView(item)
                        .opacity(screen == item ? 1 : 0)
                        .allowsHitTesting(screen == item)
                        .accessibilityHidden(screen != item)
                        .zIndex(screen == item ? 1 : 0)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private func screenView(_ item: AppScreen) -> some View {
        switch item {
        case .dashboard: DashboardView()
        case .calendar: CalendarView()
        case .plan: DebtPlanView()
        case .calculator: EMICalculatorView()
        case .loans: LoansView(section: .loans)
        case .cards: LoansView(section: .cards)
        case .chitty: LoansView(section: .chitty)
        case .payLater: LoansView(section: .payLater)
        case .lent: LentBorrowedView()
        case .backup: BackupView()
        }
    }

    // MARK: Bottom bar

    private var bottomBar: some View {
        HStack(spacing: 0) {
            ForEach(AppScreen.bottom) { item in
                Button {
                    select(item)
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
                    .background {
                        if screen == item {
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(Theme.brand)
                                .matchedGeometryEffect(id: "bottomPill", in: bottomNS)
                        }
                    }
                    .contentShape(Rectangle())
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
    /// Glass is used only here, on the navigation layer.
    @ViewBuilder
    func glassBar() -> some View {
        let shape = RoundedRectangle(cornerRadius: 28, style: .continuous)
        if #available(iOS 26.0, *) {
            self.glassEffect(.regular, in: shape)
        } else {
            self
                .background(.ultraThinMaterial, in: shape)
                .overlay(shape.strokeBorder(Theme.border, lineWidth: 0.75))
        }
    }
}
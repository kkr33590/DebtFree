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
    @State private var showSettings = false

    @Namespace private var topNS
    @Namespace private var bottomNS
    @Namespace private var glassNS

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
                .padding(.horizontal, 10)
                .padding(.bottom, 2)
        }
        .sensoryFeedback(.selection, trigger: screen)
        .sheet(isPresented: $showSettings) { SettingsView() }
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

    /// Selected pill: gradient fill with a thin light edge. No shadow.
    private func pill(corner: CGFloat) -> some View {
        let shape = RoundedRectangle(cornerRadius: corner, style: .continuous)
        return shape
            .fill(Theme.gradient)
            .overlay(shape.strokeBorder(Color.white.opacity(0.28), lineWidth: 0.75))
    }

    // MARK: Header

    private var header: some View {
        HStack(spacing: 10) {
            Image(systemName: "indianrupeesign")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 34, height: 34)
                .background(Theme.gradient,
                            in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.28), lineWidth: 0.75))
            VStack(alignment: .leading, spacing: 1) {
                Text("Debt-Free")
                    .font(.appSize(18, .semibold, rounded: true))
                    .foregroundStyle(Theme.ink)
                Text(todayText)
                    .font(.app(.footnote))
                    .foregroundStyle(Theme.muted)
            }
            Spacer()
            languageToggle
            settingsButton
        }
        .padding(.horizontal, 16)
        .padding(.top, 4)
        .padding(.bottom, 6)
    }

    private var settingsButton: some View {
        Button {
            showSettings = true
        } label: {
            Image(systemName: "gearshape")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Theme.ink)
                .frame(width: 32, height: 32)
                .background(Theme.card, in: Circle())
                .overlay(Circle().strokeBorder(Theme.edge, lineWidth: 0.8))
        }
        .buttonStyle(.plain)
    }

    private var languageToggle: some View {
        HStack(spacing: 2) {
            languageButton("EN", selected: !chosenMalayalam) { setLanguage(malayalam: false) }
            languageButton("മല", selected: chosenMalayalam) { setLanguage(malayalam: true) }
        }
        .padding(2)
        .background(Theme.card, in: Capsule())
        .overlay(Capsule().strokeBorder(Theme.edge, lineWidth: 0.8))
    }

    private func languageButton(_ title: String, selected: Bool,
                                action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(verbatim: title)
                .font(.app(.footnote, .semibold))
                .foregroundStyle(selected ? Color.white : Theme.ink)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(selected ? Theme.brand : Color.clear, in: Capsule())
        }
        .buttonStyle(.plain)
    }

    // MARK: Top tabs

    private var topTabs: some View {
        HStack(spacing: 3) {
            ForEach(AppScreen.top) { item in
                Button {
                    select(item)
                } label: {
                    Text(item.title)
                        .font(.app(.footnote, .medium))
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)
                        .foregroundStyle(screen == item ? Color.white : Theme.ink)
                        .frame(maxWidth: .infinity, minHeight: 34)
                        .padding(.horizontal, 3)
                        .background {
                            if screen == item {
                                pill(corner: 12)
                                    .matchedGeometryEffect(id: "topPill", in: topNS)
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 15, style: .continuous)
            .stroke(Theme.glow.opacity(0.07), lineWidth: 5))
        .overlay(RoundedRectangle(cornerRadius: 15, style: .continuous)
            .strokeBorder(Theme.edge, lineWidth: 0.9))
        .padding(.horizontal, 14)
        .padding(.bottom, 4)
    }

    // MARK: Screens

    private var screens: some View {
        ZStack {
            ForEach(AppScreen.allCases) { item in
                if visited.contains(item) {
                    screenView(item)
                        .environment(\.isScreenActive, screen == item)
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

    /// iOS 26+: every option is its own Liquid Glass button. Older iOS: frosted bar.
    @ViewBuilder
    private var bottomBar: some View {
        if #available(iOS 26.0, *) {
            glassBottomBar
        } else {
            classicBottomBar
        }
    }

    private func barLabel(_ item: AppScreen) -> some View {
        VStack(spacing: 3) {
            Image(systemName: item.icon)
                .font(.system(size: 17))
            Text(item.title)
                .font(.appSize(10, .medium))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, minHeight: 46)
        .padding(.vertical, 2)
        .contentShape(Rectangle())
    }

    @available(iOS 26.0, *)
    private var glassBottomBar: some View {
        GlassEffectContainer(spacing: 6) {
            HStack(spacing: 6) {
                ForEach(AppScreen.bottom) { item in
                    let selected = screen == item
                    Button {
                        select(item)
                    } label: {
                        barLabel(item)
                            .foregroundStyle(selected ? Color.white : Theme.ink)
                    }
                    .buttonStyle(.plain)
                    .glassEffect(
                        selected
                            ? Glass.regular.tint(Theme.brand.opacity(0.6)).interactive()
                            : Glass.regular.interactive(),
                        in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .glassEffectID(item.id, in: glassNS)
                }
            }
        }
    }

    private var classicBottomBar: some View {
        let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)
        return HStack(spacing: 0) {
            ForEach(AppScreen.bottom) { item in
                Button {
                    select(item)
                } label: {
                    barLabel(item)
                        .foregroundStyle(screen == item ? Color.white : Theme.muted)
                        .background {
                            if screen == item {
                                pill(corner: 14)
                                    .matchedGeometryEffect(id: "bottomPill", in: bottomNS)
                            }
                        }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(.ultraThinMaterial, in: shape)
        .overlay(shape.stroke(Theme.glow.opacity(0.07), lineWidth: 6))
        .overlay(shape.strokeBorder(Theme.edge, lineWidth: 0.9))
    }
}
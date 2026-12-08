import AppKit
import Foundation
import ServiceManagement
import SwiftUI

enum AppAppearance: String, CaseIterable, Identifiable, Sendable {
    case system
    case light
    case dark

    var id: String { rawValue }
}

enum AppLanguage: String, CaseIterable, Identifiable, Sendable {
    case simplifiedChinese = "zh-Hans"
    case traditionalChinese = "zh-Hant"
    case english = "en"
    case japanese = "ja"
    case korean = "ko"
    case spanish = "es"

    var id: String { rawValue }

    var locale: Locale {
        Locale(identifier: rawValue)
    }

    var nativeName: String {
        switch self {
        case .simplifiedChinese: "简体中文"
        case .traditionalChinese: "繁體中文"
        case .english: "English"
        case .japanese: "日本語"
        case .korean: "한국어"
        case .spanish: "Español"
        }
    }

    var searchTerms: [String] {
        switch self {
        case .simplifiedChinese:
            [nativeName, "Chinese", "Simplified Chinese", "zh-Hans", "中文", "简体"]
        case .traditionalChinese:
            [nativeName, "Chinese", "Traditional Chinese", "zh-Hant", "中文", "繁体", "繁體"]
        case .english:
            [nativeName, "English", "en", "英语", "英語", "영어", "inglés"]
        case .japanese:
            [nativeName, "Japanese", "ja", "日语", "日語", "일본어", "japonés"]
        case .korean:
            [nativeName, "Korean", "ko", "韩语", "韓語", "한국어", "coreano"]
        case .spanish:
            [nativeName, "Spanish", "es", "西班牙语", "スペイン語", "스페인어", "español"]
        }
    }

    static func systemDefault(from preferredLanguages: [String]) -> AppLanguage {
        guard let identifier = preferredLanguages.first else { return .english }
        let components = identifier
            .replacingOccurrences(of: "_", with: "-")
            .split(separator: "-")
            .map { $0.lowercased() }

        guard let languageCode = components.first else { return .english }
        switch languageCode {
        case "zh":
            if components.contains("hant")
                || components.contains("tw")
                || components.contains("hk")
                || components.contains("mo") {
                return .traditionalChinese
            }
            return .simplifiedChinese
        case "en":
            return .english
        case "ja":
            return .japanese
        case "ko":
            return .korean
        case "es":
            return .spanish
        default:
            return .english
        }
    }
}

protocol LaunchAtLoginManaging {
    func setEnabled(_ isEnabled: Bool) throws
}

struct SystemLaunchAtLoginManager: LaunchAtLoginManaging {
    func setEnabled(_ isEnabled: Bool) throws {
#if DEBUG
        // Debug executables are launched from changing SwiftPM build paths. Registering
        // each path makes macOS keep a separate Login Item for every debug run.
        return
#else
        let service = SMAppService.mainApp

        if isEnabled {
            guard service.status != .enabled, service.status != .requiresApproval else { return }
            try service.register()
        } else {
            guard service.status == .enabled || service.status == .requiresApproval else { return }
            try service.unregister()
        }
#endif
    }
}

enum AutomaticRefreshInterval: String, CaseIterable, Identifiable, Sendable {
    case oneMinute
    case twoMinutes
    case fiveMinutes
    case tenMinutes
    case fifteenMinutes
    case thirtyMinutes
    case custom

    var id: String { rawValue }

    var presetMinutes: Int? {
        switch self {
        case .oneMinute: 1
        case .twoMinutes: 2
        case .fiveMinutes: 5
        case .tenMinutes: 10
        case .fifteenMinutes: 15
        case .thirtyMinutes: 30
        case .custom: nil
        }
    }

    static func preset(for minutes: Int) -> AutomaticRefreshInterval? {
        allCases.first { $0.presetMinutes == minutes }
    }
}

enum DashboardSection: String, CaseIterable, Identifiable, Sendable {
    case quota
    // Keep the installed clock module's storage identity when changing its time zone.
    case pacificClock = "utcClock"
    case tokenActivity
    case activityOverview
    case monthlyUsage
    case usageHeatmap
    case usageSummary
    case creditsBalance
    case resetCredits

    var id: String { rawValue }
}

@MainActor
final class AppSettings: ObservableObject {
    static let shared = AppSettings()
    static let menuBarIconSizeRange: ClosedRange<Double> = 12...22
    static let defaultMenuBarIconSize: Double = 18

    @Published var fontSettings: MeterFontSettings {
        didSet {
            let sanitized = fontSettings.sanitized
            if sanitized != fontSettings { fontSettings = sanitized }
            guard sanitized != oldValue else { return }
            if let data = try? JSONEncoder().encode(sanitized) {
                defaults.set(data, forKey: Keys.fontSettings)
            }
        }
    }

    @Published var quotaStatusMessages: QuotaStatusMessages {
        didSet {
            let sanitized = quotaStatusMessages.sanitized
            if sanitized != quotaStatusMessages { quotaStatusMessages = sanitized }
            guard sanitized != oldValue else { return }
            if let data = try? JSONEncoder().encode(sanitized) {
                defaults.set(data, forKey: Keys.quotaStatusMessages)
            }
        }
    }

    @Published var menuBarIconSize: Double {
        didSet {
            let sanitized = Self.sanitizedMenuBarIconSize(menuBarIconSize)
            if sanitized != menuBarIconSize {
                menuBarIconSize = sanitized
            }
            defaults.set(sanitized, forKey: Keys.menuBarIconSize)
        }
    }

    @Published var menuBarSource: MenuBarSource {
        didSet { defaults.set(menuBarSource.rawValue, forKey: Keys.menuBarSource) }
    }

    @Published var antigravityEnabled: Bool {
        didSet {
            defaults.set(antigravityEnabled, forKey: Keys.antigravityEnabled)
            if !antigravityEnabled, activeAgent == .antigravity { activeAgent = .codex }
        }
    }

    @Published var agyExecutablePath: String {
        didSet { defaults.set(agyExecutablePath, forKey: Keys.agyExecutablePath) }
    }

    @Published private(set) var activeAgent: AgentKind = .codex
    @Published private var panelOrders: [AgentKind: [AgentPanelCard]] = [:]
    @Published private var hiddenAntigravityCards: Set<AgentPanelCard> = []

    var enabledAgents: [AgentKind] { antigravityEnabled ? AgentKind.allCases : [.codex] }
    var menuBarAgents: [AgentKind] { antigravityEnabled ? menuBarSource.agents : [.codex] }

    func selectAgent(_ agent: AgentKind) {
        guard enabledAgents.contains(agent), activeAgent != agent else { return }
        activeAgent = agent
    }

    @Published var appearance: AppAppearance {
        didSet {
            defaults.set(appearance.rawValue, forKey: Keys.appearance)
            applyAppearance()
        }
    }

    @Published var language: AppLanguage {
        didSet {
            defaults.set(language.rawValue, forKey: Keys.language)
        }
    }

    @Published var launchAtLogin: Bool {
        didSet {
            guard !isRestoringLaunchAtLogin else { return }
            applyStartupChange(.login, enabled: launchAtLogin, previousValue: oldValue)
        }
    }

    @Published private(set) var launchAtLoginErrorDescription: String?

    @Published var followCodexApp: Bool {
        didSet {
            guard !isRestoringFollowCodexApp else { return }
            applyStartupChange(.codex, enabled: followCodexApp, previousValue: oldValue)
        }
    }

    @Published private(set) var followCodexAppErrorDescription: String?

    var followCodexAppRequiresApproval: Bool {
        followCodexApp && codexLifecycleManager.requiresApproval
    }

    @Published var showQuotaCard: Bool {
        didSet { defaults.set(showQuotaCard, forKey: Keys.showQuotaCard) }
    }

    @Published var showTokenActivityCard: Bool {
        didSet { defaults.set(showTokenActivityCard, forKey: Keys.showTokenActivityCard) }
    }

    @Published var showPacificClockCard: Bool {
        didSet { defaults.set(showPacificClockCard, forKey: Keys.showPacificClockCard) }
    }

    @Published var showActivityOverviewCard: Bool {
        didSet { defaults.set(showActivityOverviewCard, forKey: Keys.showActivityOverviewCard) }
    }

    @Published var showMonthlyUsageCard: Bool {
        didSet { defaults.set(showMonthlyUsageCard, forKey: Keys.showMonthlyUsageCard) }
    }

    @Published var monthlyUsageMonthCount: Int {
        didSet {
            let sanitized = Self.sanitizedMonthlyUsageMonthCount(monthlyUsageMonthCount)
            if sanitized != monthlyUsageMonthCount { monthlyUsageMonthCount = sanitized }
            defaults.set(sanitized, forKey: Keys.monthlyUsageMonthCount)
        }
    }

    @Published var usageStatisticsPeriod: UsagePeriod {
        didSet {
            if usageStatisticsPeriod == .hour { usageStatisticsPeriod = .day }
            defaults.set(usageStatisticsPeriod.rawValue, forKey: Keys.usageStatisticsPeriod)
        }
    }

    @Published var usageStatisticsDayCount: Int {
        didSet {
            let sanitized = UsagePeriod.day.sanitizedRange(usageStatisticsDayCount)
            if sanitized != usageStatisticsDayCount { usageStatisticsDayCount = sanitized }
            defaults.set(sanitized, forKey: Keys.usageStatisticsDayCount)
        }
    }

    @Published var usageStatisticsWeekCount: Int {
        didSet {
            let sanitized = UsagePeriod.week.sanitizedRange(usageStatisticsWeekCount)
            if sanitized != usageStatisticsWeekCount { usageStatisticsWeekCount = sanitized }
            defaults.set(sanitized, forKey: Keys.usageStatisticsWeekCount)
        }
    }

    @Published var usageStatisticsHourCount: Int {
        didSet {
            let sanitized = UsagePeriod.hour.sanitizedRange(usageStatisticsHourCount)
            if sanitized != usageStatisticsHourCount { usageStatisticsHourCount = sanitized }
            defaults.set(sanitized, forKey: Keys.usageStatisticsHourCount)
        }
    }

    @Published var usageStatisticsYearCount: Int {
        didSet {
            let sanitized = UsagePeriod.year.sanitizedRange(usageStatisticsYearCount)
            if sanitized != usageStatisticsYearCount { usageStatisticsYearCount = sanitized }
            defaults.set(sanitized, forKey: Keys.usageStatisticsYearCount)
        }
    }

    func usageStatisticsRange(for period: UsagePeriod) -> Int {
        switch period {
        case .hour: usageStatisticsHourCount
        case .day: usageStatisticsDayCount
        case .week: usageStatisticsWeekCount
        case .month: monthlyUsageMonthCount
        case .year: usageStatisticsYearCount
        }
    }

    func setUsageStatisticsRange(_ count: Int, for period: UsagePeriod) {
        switch period {
        case .hour: usageStatisticsHourCount = count
        case .day: usageStatisticsDayCount = count
        case .week: usageStatisticsWeekCount = count
        case .month: monthlyUsageMonthCount = count
        case .year: usageStatisticsYearCount = count
        }
    }

    @Published var showUsageHeatmapCard: Bool {
        didSet { defaults.set(showUsageHeatmapCard, forKey: Keys.showUsageHeatmapCard) }
    }

    @Published var showUsageSummaryCard: Bool {
        didSet { defaults.set(showUsageSummaryCard, forKey: Keys.showUsageSummaryCard) }
    }

    @Published var showCreditsBalanceCard: Bool {
        didSet { defaults.set(showCreditsBalanceCard, forKey: Keys.showCreditsBalanceCard) }
    }

    @Published var showResetCreditsCard: Bool {
        didSet { defaults.set(showResetCreditsCard, forKey: Keys.showResetCreditsCard) }
    }

    @Published var dashboardSectionOrder: [DashboardSection] {
        didSet {
            let sanitized = Self.sanitizedDashboardSectionOrder(dashboardSectionOrder)
            guard sanitized == dashboardSectionOrder else {
                dashboardSectionOrder = sanitized
                return
            }
            defaults.set(dashboardSectionOrder.map(\.rawValue), forKey: Keys.dashboardSectionOrder)
        }
    }

    @Published var automaticRefreshInterval: AutomaticRefreshInterval {
        didSet {
            defaults.set(automaticRefreshInterval.rawValue, forKey: Keys.automaticRefreshIntervalOption)
            persistEffectiveRefreshInterval()
        }
    }

    @Published var customRefreshIntervalMinutes: Int {
        didSet {
            let sanitized = Self.sanitizedRefreshMinutes(customRefreshIntervalMinutes)
            guard sanitized == customRefreshIntervalMinutes else {
                customRefreshIntervalMinutes = sanitized
                return
            }
            defaults.set(customRefreshIntervalMinutes, forKey: Keys.customRefreshIntervalMinutes)
            if automaticRefreshInterval == .custom {
                persistEffectiveRefreshInterval()
            }
        }
    }

    private let defaults: any PreferencesStore
    private let launchAtLoginManager: any LaunchAtLoginManaging
    private let codexLifecycleManager: any CodexLifecycleManaging
    private var isRestoringLaunchAtLogin = false
    private var isRestoringFollowCodexApp = false

    private enum StartupService {
        case login, codex

        var other: StartupService { self == .login ? .codex : .login }
    }

    private func applyStartupChange(_ service: StartupService, enabled: Bool, previousValue: Bool) {
        let other = service.other
        let shouldDisableOther = enabled && (other == .login ? launchAtLogin : followCodexApp)
        if shouldDisableOther {
            do {
                // Never register the new mode while the competing service is enabled.
                try setStartupService(other, enabled: false)
                setStartupValue(other, enabled: false)
                setStartupError(other, message: nil)
            } catch {
                setStartupValue(service, enabled: previousValue)
                setStartupError(service, message: error.localizedDescription)
                return
            }
        }

        do {
            try setStartupService(service, enabled: enabled)
            defaults.set(enabled, forKey: service == .login ? Keys.launchAtLogin : Keys.followCodexApp)
            setStartupError(service, message: nil)
        } catch {
            setStartupValue(service, enabled: previousValue)
            var message = error.localizedDescription
            if shouldDisableOther {
                do {
                    try setStartupService(other, enabled: true)
                    setStartupValue(other, enabled: true)
                } catch {
                    // Keep the successfully disabled mode off when restoration fails.
                    setStartupError(other, message: error.localizedDescription)
                    message += " Could not restore the previous startup setting: \(error.localizedDescription)"
                }
            }
            setStartupError(service, message: message)
        }
    }

    private func setStartupService(_ service: StartupService, enabled: Bool) throws {
        switch service {
        case .login: try launchAtLoginManager.setEnabled(enabled)
        case .codex: try codexLifecycleManager.setEnabled(enabled)
        }
    }

    private func setStartupValue(_ service: StartupService, enabled: Bool) {
        switch service {
        case .login:
            isRestoringLaunchAtLogin = true
            launchAtLogin = enabled
            isRestoringLaunchAtLogin = false
            defaults.set(enabled, forKey: Keys.launchAtLogin)
        case .codex:
            isRestoringFollowCodexApp = true
            followCodexApp = enabled
            isRestoringFollowCodexApp = false
            defaults.set(enabled, forKey: Keys.followCodexApp)
        }
    }

    private func setStartupError(_ service: StartupService, message: String?) {
        switch service {
        case .login: launchAtLoginErrorDescription = message
        case .codex: followCodexAppErrorDescription = message
        }
    }

    init(
        defaults: any PreferencesStore = SQLitePreferences.shared,
        preferredLanguages: [String] = Locale.preferredLanguages,
        launchAtLoginManager: any LaunchAtLoginManaging = SystemLaunchAtLoginManager(),
        codexLifecycleManager: any CodexLifecycleManaging = SystemCodexLifecycleManager()
    ) {
        self.defaults = defaults
        self.launchAtLoginManager = launchAtLoginManager
        self.codexLifecycleManager = codexLifecycleManager
        fontSettings = (defaults.object(forKey: Keys.fontSettings) as? Data)
            .flatMap { try? JSONDecoder().decode(MeterFontSettings.self, from: $0) }?
            .sanitized ?? MeterFontSettings()
        quotaStatusMessages = (defaults.object(forKey: Keys.quotaStatusMessages) as? Data)
            .flatMap { try? JSONDecoder().decode(QuotaStatusMessages.self, from: $0) }?
            .sanitized ?? QuotaStatusMessages()
        menuBarIconSize = Self.sanitizedMenuBarIconSize(
            (defaults.object(forKey: Keys.menuBarIconSize) as? NSNumber)?.doubleValue
                ?? Self.defaultMenuBarIconSize
        )
        menuBarSource = defaults.string(forKey: Keys.menuBarSource).flatMap(MenuBarSource.init(rawValue:)) ?? .codex
        antigravityEnabled = (defaults.object(forKey: Keys.antigravityEnabled) as? NSNumber)?.boolValue ?? true
        agyExecutablePath = defaults.string(forKey: Keys.agyExecutablePath) ?? ""
        appearance = defaults.string(forKey: Keys.appearance)
            .flatMap(AppAppearance.init(rawValue:)) ?? .system
        language = defaults.string(forKey: Keys.language)
            .flatMap(AppLanguage.init(rawValue:))
            ?? AppLanguage.systemDefault(from: preferredLanguages)
        let storedFollowCodexApp = (defaults.object(forKey: Keys.followCodexApp) as? NSNumber)?.boolValue ?? false
        launchAtLogin = storedFollowCodexApp
            ? false
            : (defaults.object(forKey: Keys.launchAtLogin) as? NSNumber)?.boolValue ?? true
        followCodexApp = storedFollowCodexApp
        showQuotaCard = (defaults.object(forKey: Keys.showQuotaCard) as? NSNumber)?.boolValue ?? true
        showPacificClockCard = (defaults.object(forKey: Keys.showPacificClockCard) as? NSNumber)?.boolValue ?? true
        showTokenActivityCard = (
            defaults.object(forKey: Keys.showTokenActivityCard) as? NSNumber
        )?.boolValue ?? true
        showActivityOverviewCard = (defaults.object(forKey: Keys.showActivityOverviewCard) as? NSNumber)?.boolValue
            ?? (defaults.object(forKey: Keys.showTokenActivityCard) as? NSNumber)?.boolValue ?? true
        showMonthlyUsageCard = (defaults.object(forKey: Keys.showMonthlyUsageCard) as? NSNumber)?.boolValue ?? true
        monthlyUsageMonthCount = Self.sanitizedMonthlyUsageMonthCount(
            (defaults.object(forKey: Keys.monthlyUsageMonthCount) as? NSNumber)?.intValue ?? 6
        )
        usageStatisticsPeriod = defaults.string(forKey: Keys.usageStatisticsPeriod)
            .flatMap(UsagePeriod.init(rawValue:))
            .map { $0 == .hour ? .day : $0 } ?? .day
        usageStatisticsHourCount = UsagePeriod.hour.sanitizedRange(
            (defaults.object(forKey: Keys.usageStatisticsHourCount) as? NSNumber)?.intValue ?? 24
        )
        usageStatisticsDayCount = UsagePeriod.day.sanitizedRange(
            (defaults.object(forKey: Keys.usageStatisticsDayCount) as? NSNumber)?.intValue ?? 7
        )
        usageStatisticsWeekCount = UsagePeriod.week.sanitizedRange(
            (defaults.object(forKey: Keys.usageStatisticsWeekCount) as? NSNumber)?.intValue ?? UsagePeriod.week.defaultRange
        )
        usageStatisticsYearCount = UsagePeriod.year.sanitizedRange(
            (defaults.object(forKey: Keys.usageStatisticsYearCount) as? NSNumber)?.intValue ?? 3
        )
        showUsageHeatmapCard = (
            defaults.object(forKey: Keys.showUsageHeatmapCard) as? NSNumber
        )?.boolValue ?? true
        showUsageSummaryCard = (
            defaults.object(forKey: Keys.showUsageSummaryCard) as? NSNumber
        )?.boolValue ?? true
        showCreditsBalanceCard = (
            defaults.object(forKey: Keys.showCreditsBalanceCard) as? NSNumber
        )?.boolValue ?? true
        showResetCreditsCard = (
            defaults.object(forKey: Keys.showResetCreditsCard) as? NSNumber
        )?.boolValue ?? true
        let legacyOrder = (defaults.stringArray(forKey: Keys.dashboardSectionOrder) ?? [])
            .compactMap(DashboardSection.init(rawValue:))
        dashboardSectionOrder = Self.sanitizedDashboardSectionOrder(legacyOrder)
        let legacyMinutes = defaults.integer(forKey: Keys.automaticRefreshIntervalMinutes)
        let legacyPreset = AutomaticRefreshInterval.preset(for: legacyMinutes)
        let storedCustomMinutes = (defaults.object(forKey: Keys.customRefreshIntervalMinutes) as? NSNumber)?.intValue
        customRefreshIntervalMinutes = Self.sanitizedRefreshMinutes(
            storedCustomMinutes ?? (legacyMinutes > 0 && legacyPreset == nil ? legacyMinutes : 20)
        )
        if let storedOption = defaults.string(forKey: Keys.automaticRefreshIntervalOption)
            .flatMap(AutomaticRefreshInterval.init(rawValue:)) {
            automaticRefreshInterval = storedOption
        } else if let legacyPreset {
            automaticRefreshInterval = legacyPreset
        } else if legacyMinutes > 0 {
            automaticRefreshInterval = .custom
        } else {
            automaticRefreshInterval = .twoMinutes
        }

        for agent in AgentKind.allCases {
            if let savedOrder = defaults.stringArray(forKey: Keys.panelOrder(agent)) {
                panelOrders[agent] = Self.sanitizedPanelOrder(savedOrder.compactMap(AgentPanelCard.init(rawValue:)), for: agent)
            }
        }
        if panelOrders[.codex] == nil, !legacyOrder.isEmpty, legacyOrder != DashboardSection.allCases {
            let migrated = Self.sanitizedPanelOrder(legacyOrder.compactMap(AgentPanelCard.init(legacy:)), for: .codex)
            panelOrders[.codex] = migrated
            defaults.set(migrated.map(\.rawValue), forKey: Keys.panelOrder(.codex))
        }
        hiddenAntigravityCards = Set((defaults.stringArray(forKey: Keys.hiddenAntigravityCards) ?? [])
            .compactMap(AgentPanelCard.init(rawValue:))).intersection(AgentPanelCard.cards(for: .antigravity))

        defaults.set(language.rawValue, forKey: Keys.language)
        defaults.set(launchAtLogin, forKey: Keys.launchAtLogin)
        defaults.set(followCodexApp, forKey: Keys.followCodexApp)
        defaults.set(showQuotaCard, forKey: Keys.showQuotaCard)
        defaults.set(showPacificClockCard, forKey: Keys.showPacificClockCard)
        defaults.set(showTokenActivityCard, forKey: Keys.showTokenActivityCard)
        defaults.set(showActivityOverviewCard, forKey: Keys.showActivityOverviewCard)
        defaults.set(showMonthlyUsageCard, forKey: Keys.showMonthlyUsageCard)
        defaults.set(monthlyUsageMonthCount, forKey: Keys.monthlyUsageMonthCount)
        defaults.set(usageStatisticsPeriod.rawValue, forKey: Keys.usageStatisticsPeriod)
        defaults.set(usageStatisticsHourCount, forKey: Keys.usageStatisticsHourCount)
        defaults.set(usageStatisticsDayCount, forKey: Keys.usageStatisticsDayCount)
        defaults.set(usageStatisticsWeekCount, forKey: Keys.usageStatisticsWeekCount)
        defaults.set(usageStatisticsYearCount, forKey: Keys.usageStatisticsYearCount)
        defaults.set(showUsageHeatmapCard, forKey: Keys.showUsageHeatmapCard)
        defaults.set(showUsageSummaryCard, forKey: Keys.showUsageSummaryCard)
        defaults.set(showCreditsBalanceCard, forKey: Keys.showCreditsBalanceCard)
        defaults.set(showResetCreditsCard, forKey: Keys.showResetCreditsCard)
        defaults.set(dashboardSectionOrder.map(\.rawValue), forKey: Keys.dashboardSectionOrder)
        do {
            try launchAtLoginManager.setEnabled(launchAtLogin)
        } catch {
            launchAtLoginErrorDescription = error.localizedDescription
        }
        do {
            try codexLifecycleManager.setEnabled(followCodexApp)
        } catch {
            followCodexAppErrorDescription = error.localizedDescription
        }
        applyAppearance()
    }

    var automaticRefreshIntervalMinutes: Int {
        automaticRefreshInterval.presetMinutes ?? customRefreshIntervalMinutes
    }

    var automaticRefreshIntervalNanoseconds: UInt64 {
        UInt64(automaticRefreshIntervalMinutes) * 60 * 1_000_000_000
    }

    func panelOrder(for agent: AgentKind) -> [AgentPanelCard] {
        panelOrders[agent] ?? AgentPanelCard.cards(for: agent)
    }

    func movePanelCard(_ card: AgentPanelCard, to target: AgentPanelCard, for agent: AgentKind) {
        var order = panelOrder(for: agent)
        guard card != target, let from = order.firstIndex(of: card), let to = order.firstIndex(of: target) else { return }
        order.remove(at: from)
        order.insert(card, at: to)
        panelOrders[agent] = order
        defaults.set(order.map(\.rawValue), forKey: Keys.panelOrder(agent))
    }

    func isPanelCardVisible(_ card: AgentPanelCard) -> Bool {
        switch card {
        case .codexQuota: showQuotaCard
        case .codexToday: showTokenActivityCard
        case .codexAssets: showCreditsBalanceCard || showResetCreditsCard
        case .codexHistory: showMonthlyUsageCard
        case .codexActivity: showActivityOverviewCard || showUsageHeatmapCard || showUsageSummaryCard
        default: !hiddenAntigravityCards.contains(card)
        }
    }

    func setPanelCardVisible(_ card: AgentPanelCard, _ visible: Bool) {
        switch card {
        case .codexQuota: showQuotaCard = visible
        case .codexToday: showTokenActivityCard = visible
        case .codexAssets:
            showCreditsBalanceCard = visible
            showResetCreditsCard = visible
        case .codexHistory: showMonthlyUsageCard = visible
        case .codexActivity:
            showActivityOverviewCard = visible
            showUsageHeatmapCard = visible
            showUsageSummaryCard = visible
        default:
            if visible { hiddenAntigravityCards.remove(card) }
            else { hiddenAntigravityCards.insert(card) }
            defaults.set(hiddenAntigravityCards.map(\.rawValue).sorted(), forKey: Keys.hiddenAntigravityCards)
        }
    }

    private static func sanitizedPanelOrder(_ order: [AgentPanelCard], for agent: AgentKind) -> [AgentPanelCard] {
        let available = AgentPanelCard.cards(for: agent)
        var added = Set<AgentPanelCard>()
        return (order + available).filter { available.contains($0) && added.insert($0).inserted }
    }

    func isDashboardSectionVisible(_ section: DashboardSection) -> Bool {
        switch section {
        case .quota: showQuotaCard
        case .pacificClock: showPacificClockCard
        case .tokenActivity: showTokenActivityCard
        case .activityOverview: showActivityOverviewCard
        case .monthlyUsage: showMonthlyUsageCard
        case .usageHeatmap: showUsageHeatmapCard
        case .usageSummary: showUsageSummaryCard
        case .creditsBalance: showCreditsBalanceCard
        case .resetCredits: showResetCreditsCard
        }
    }

    func moveDashboardSections(fromOffsets offsets: IndexSet, toOffset destination: Int) {
        let sourceIndices = offsets.sorted()
        guard !sourceIndices.isEmpty,
              sourceIndices.allSatisfy(dashboardSectionOrder.indices.contains)
        else { return }

        let movingSections = sourceIndices.map { dashboardSectionOrder[$0] }
        let remainingSections = dashboardSectionOrder.enumerated().compactMap { index, section in
            offsets.contains(index) ? nil : section
        }
        let removedBeforeDestination = sourceIndices.filter { $0 < destination }.count
        let insertionIndex = min(
            max(destination - removedBeforeDestination, 0),
            remainingSections.count
        )

        var reordered = remainingSections
        reordered.insert(contentsOf: movingSections, at: insertionIndex)
        dashboardSectionOrder = reordered
    }

    func applyAppearance() {
        switch appearance {
        case .system:
            NSApplication.shared.appearance = nil
        case .light:
            NSApplication.shared.appearance = NSAppearance(named: .aqua)
        case .dark:
            NSApplication.shared.appearance = NSAppearance(named: .darkAqua)
        }

        // Every window inherits the single application-level appearance. Clearing
        // stale per-window overrides is essential when returning to system mode.
        for window in NSApplication.shared.windows {
            window.appearance = nil
        }
    }

    private func persistEffectiveRefreshInterval() {
        defaults.set(automaticRefreshIntervalMinutes, forKey: Keys.automaticRefreshIntervalMinutes)
    }

    private static func sanitizedMenuBarIconSize(_ size: Double) -> Double {
        guard size.isFinite else { return defaultMenuBarIconSize }
        return min(max(size, menuBarIconSizeRange.lowerBound), menuBarIconSizeRange.upperBound)
    }

    private static func sanitizedMonthlyUsageMonthCount(_ count: Int) -> Int {
        [3, 6, 12].contains(count) ? count : 6
    }

    private static func sanitizedRefreshMinutes(_ minutes: Int) -> Int {
        min(max(minutes, 1), 1_440)
    }

    private static func sanitizedDashboardSectionOrder(
        _ sections: [DashboardSection]
    ) -> [DashboardSection] {
        var seen = Set<DashboardSection>()
        var result = sections.filter { seen.insert($0).inserted }
        // Preserve existing relative order and place the new clock below quota on upgrade.
        if !result.isEmpty, !seen.contains(.pacificClock) {
            let index = result.firstIndex(of: .quota).map { $0 + 1 }
                ?? result.firstIndex(of: .tokenActivity) ?? 0
            result.insert(.pacificClock, at: index)
            seen.insert(.pacificClock)
        }
        // Insert the new card beside token activity when migrating an existing order.
        if !result.isEmpty, !seen.contains(.monthlyUsage), let index = result.firstIndex(of: .tokenActivity) {
            result.insert(.monthlyUsage, at: index + 1)
            seen.insert(.monthlyUsage)
        }
        if !result.isEmpty, !seen.contains(.activityOverview), let index = result.firstIndex(of: .tokenActivity) {
            result.insert(.activityOverview, at: index + 1)
            seen.insert(.activityOverview)
        }
        result.append(contentsOf: DashboardSection.allCases.filter { seen.insert($0).inserted })
        return result
    }

    private enum Keys {
        static let fontSettings = "meterFontSettings"
        static let quotaStatusMessages = "quotaStatusMessages"
        static let menuBarIconSize = "menuBarIconSize"
        static let menuBarSource = "menuBarSource"
        static let antigravityEnabled = "antigravityEnabled"
        static let agyExecutablePath = "agyExecutablePath"
        static let hiddenAntigravityCards = "hiddenAntigravityCards"
        static func panelOrder(_ agent: AgentKind) -> String { "panelCardOrder.\(agent.rawValue)" }
        static let appearance = "appAppearance"
        static let language = "appLanguage"
        static let launchAtLogin = "launchAtLogin"
        static let followCodexApp = "followCodexApp"
        static let showQuotaCard = "showQuotaCard"
        static let showPacificClockCard = "showUTCClockCard"
        static let showTokenActivityCard = "showTokenActivityCard"
        static let showActivityOverviewCard = "showActivityOverviewCard"
        static let showMonthlyUsageCard = "showMonthlyUsageCard"
        static let monthlyUsageMonthCount = "monthlyUsageMonthCount"
        static let usageStatisticsPeriod = "usageStatisticsPeriod"
        static let usageStatisticsHourCount = "usageStatisticsHourCount"
        static let usageStatisticsDayCount = "usageStatisticsDayCount"
        static let usageStatisticsWeekCount = "usageStatisticsWeekCount"
        static let usageStatisticsYearCount = "usageStatisticsYearCount"
        static let showUsageHeatmapCard = "showUsageHeatmapCard"
        static let showUsageSummaryCard = "showUsageSummaryCard"
        static let showCreditsBalanceCard = "showCreditsBalanceCard"
        static let showResetCreditsCard = "showResetCreditsCard"
        static let dashboardSectionOrder = "dashboardSectionOrder"
        static let automaticRefreshIntervalOption = "automaticRefreshIntervalOption"
        static let automaticRefreshIntervalMinutes = "automaticRefreshIntervalMinutes"
        static let customRefreshIntervalMinutes = "customRefreshIntervalMinutes"
    }
}

import Foundation

enum AgentKind: String, CaseIterable, Identifiable, Sendable {
    case codex, antigravity

    var id: String { rawValue }
    var title: String { self == .codex ? "Codex" : "Antigravity" }
}

enum MenuBarSource: String, CaseIterable, Identifiable, Sendable {
    case codex, antigravity, both

    var id: String { rawValue }
    var agents: [AgentKind] {
        switch self {
        case .codex: [.codex]
        case .antigravity: [.antigravity]
        case .both: [.codex, .antigravity]
        }
    }
}

enum AgentPanelCard: String, CaseIterable, Identifiable, Sendable {
    case codexQuota, codexToday, codexAssets, codexHistory, codexActivity
    case antigravityQuota, antigravitySpent, antigravityActivity, antigravitySessions

    var id: String { rawValue }

    static func cards(for agent: AgentKind) -> [Self] {
        switch agent {
        case .codex: [.codexQuota, .codexToday, .codexAssets, .codexHistory, .codexActivity]
        case .antigravity: [.antigravityQuota, .antigravitySpent, .antigravityActivity, .antigravitySessions]
        }
    }

    init?(legacy section: DashboardSection) {
        switch section {
        case .quota: self = .codexQuota
        case .tokenActivity: self = .codexToday
        case .creditsBalance, .resetCredits: self = .codexAssets
        case .monthlyUsage: self = .codexHistory
        case .activityOverview, .usageHeatmap, .usageSummary: self = .codexActivity
        case .pacificClock: return nil
        }
    }
}

@MainActor
protocol AgentProvider: AnyObject, Sendable {
    var kind: AgentKind { get }
    var isRefreshing: Bool { get }
    var lastSuccessfulRefresh: Date? { get }
    func startIfNeeded()
    func stop()
    func rescheduleAutomaticRefresh()
    func refresh() async
}

extension UsageStore: AgentProvider {
    var kind: AgentKind { .codex }
    var lastSuccessfulRefresh: Date? { hasLoadedRemoteSnapshot ? snapshot?.fetchedAt : nil }
}

@MainActor
func refreshAgents(_ providers: [any AgentProvider], enabled: [AgentKind]) async {
    await withTaskGroup(of: Void.self) { group in
        for provider in providers where enabled.contains(provider.kind) {
            group.addTask { await provider.refresh() }
        }
    }
}

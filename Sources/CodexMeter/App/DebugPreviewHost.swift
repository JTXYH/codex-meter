#if DEBUG
import AppKit
import SwiftUI

/// Deterministic, isolated fixtures used only by the explicit demo build.
struct DebugDemoUsageLoader: CodexUsageLoading {
    var usesEnvironmentOverrides = true

    func fetchSnapshot() async throws -> CodexUsageSnapshot {
        if usesEnvironmentOverrides, ProcessInfo.processInfo.environment["CODEX_METER_DEMO_REFRESH_DELAY"] == "1" {
            try await Task.sleep(for: .seconds(3))
        }
        if usesEnvironmentOverrides, ProcessInfo.processInfo.environment["CODEX_METER_DEMO_REMOTE_FAILURE"] == "1" {
            throw CodexMeterError.server("Unable to fetch account usage")
        }
        let now = Date(), calendar = UsageCalendar.calendar
        let today = calendar.startOfDay(for: now)
        var dailyUsage = (0..<120).map { index -> DailyTokenUsage in
            let date = calendar.date(byAdding: .day, value: index - 119, to: today)!
            let recent: [Int64] = [0, 765_000_000, 945_000_000, 450_000_000, 750_000_000, 810_000_000, 560_000_000, 380_000_000]
            let age = 119 - index
            let tokens: Int64 = age < recent.count ? recent[age] : age < 15 ? 551_428_571 : Int64((index * 7 + index / 9) % 4 + 1) * 17_300_000
            return DailyTokenUsage(date: date, tokens: tokens)
        }
        var excess = max(0, dailyUsage.reduce(Int64(0)) { $0 + $1.tokens } - 12_680_000_000)
        for index in 0..<100 where excess > 0 {
            let reduction = min(excess, dailyUsage[index].tokens)
            dailyUsage[index] = DailyTokenUsage(date: dailyUsage[index].date, tokens: dailyUsage[index].tokens - reduction)
            excess -= reduction
        }
        let preview = usesEnvironmentOverrides ? ProcessInfo.processInfo.environment["CODEX_METER_QUOTA_PREVIEW"] : nil
        let remaining: Double = preview == "low" ? 16 : preview == "exhausted" ? 0 : 64
        let primary = RateLimitWindow(id: "codex-primary", bucketID: "codex", bucketName: "Codex", kind: .primary,
                                      usedPercent: 100 - remaining, windowDurationMinutes: 300,
                                      resetsAt: Calendar.current.date(bySettingHour: 22, minute: 0, second: 0, of: now))
        let secondary = RateLimitWindow(id: "codex-secondary", bucketID: "codex", bucketName: "Codex", kind: .secondary,
                                        usedPercent: 68, windowDurationMinutes: 10_080,
                                        resetsAt: Calendar.current.date(byAdding: .day, value: 3, to: Calendar.current.startOfDay(for: now)))
        return CodexUsageSnapshot(
            fetchedAt: now,
            account: CodexAccount(type: "chatgpt", email: "demo@example.com", planType: "pro"),
            rateLimitBuckets: [RateLimitBucket(id: "codex", name: "Codex", planType: "pro", hasCredits: true,
                                               unlimitedCredits: false, creditBalance: "355.00",
                                               windows: preview == "weekly" ? [secondary] : [primary, secondary])],
            usageSummary: TokenUsageSummary(lifetimeTokens: 13_760_000_000, peakDailyTokens: 1_020_000_000,
                                             longestRunningTurnSeconds: 8_280, currentStreakDays: 14, longestStreakDays: 28),
            dailyUsage: dailyUsage,
            resetCredits: RateLimitResetCredits(availableCount: 2, credits: [
                RateLimitResetCredit(id: "demo-reset-1", resetType: "codexRateLimits", status: "available",
                    grantedAt: Date(timeIntervalSince1970: 1_790_707_824), expiresAt: now.addingTimeInterval(14 * 86_400)),
                RateLimitResetCredit(id: "demo-reset-2", resetType: "codexRateLimits", status: "available",
                    grantedAt: Date(timeIntervalSince1970: 1_791_415_344), expiresAt: now.addingTimeInterval(28 * 86_400)),
            ])
        )
    }
}

actor DebugDemoLocalTokenUsageLoader: LocalTokenUsageLoading {
    private let compact: Bool

    init(compact: Bool = ProcessInfo.processInfo.environment["CODEX_METER_DEMO_LAYOUT"] == "compact") {
        self.compact = compact
    }

    func usage(at now: Date) async -> LocalTokenUsageSnapshot {
        let day = UsageCalendar.calendar.startOfDay(for: now)
        let samples: [(String, LocalTokenUsage)] = compact ? [
            ("gpt-6-astra", LocalTokenUsage(totalTokens: 377_130_000, inputTokens: 376_000_000, cachedInputTokens: 365_000_000,
                cacheWriteInputTokens: 0, outputTokens: 1_130_000, reasoningOutputTokens: 0)),
            ("codex-auto-review", LocalTokenUsage(totalTokens: 16_744_500, inputTokens: 16_710_000, cachedInputTokens: 16_000_000,
                cacheWriteInputTokens: 0, outputTokens: 34_500, reasoningOutputTokens: 0))
        ] : [
            ("gpt-6-astra", LocalTokenUsage(totalTokens: 28_900_000, inputTokens: 28_800_000, cachedInputTokens: 27_600_000,
                                           cacheWriteInputTokens: 0, outputTokens: 100_000, reasoningOutputTokens: 0)),
            (ModelTokenUsage.key("gpt-6.1-sol", tier: "fast"), LocalTokenUsage(totalTokens: 2_862_000, inputTokens: 2_830_000, cachedInputTokens: 2_510_000,
                                             cacheWriteInputTokens: 0, outputTokens: 32_000, reasoningOutputTokens: 0))
        ]
        return LocalTokenUsageSnapshot(today: samples.reduce(.zero) { $0.adding($1.1) }, lifetime: nil,
                                       dailyModelUsage: samples.map { DailyModelTokenUsage(day: day, model: $0.0, usage: $0.1) })
    }
}

struct DebugDemoAccountModelLoader: AccountModelUsageLoading {
    var compact = ProcessInfo.processInfo.environment["CODEX_METER_DEMO_LAYOUT"] == "compact"

    func fetchModels(in range: AccountModelDateRange, account: CodexAccount) async throws -> [AccountModelIdentity] {
        if compact {
            return [AccountModelIdentity(model: "gpt-6-astra", usageShare: 0.99786246),
                    AccountModelIdentity(model: "codex-auto-review", usageShare: 0.00003752),
                    AccountModelIdentity(model: "gpt-6.1-sol", serviceTier: "fast", usageShare: 0.00189891),
                    AccountModelIdentity(model: "gpt-6-luna", usageShare: 0.00013169),
                    AccountModelIdentity(model: "gpt-5.6-luna", usageShare: 0.00006942)]
        }
        return [AccountModelIdentity(model: "gpt-6-astra", usageShare: 0.8),
                AccountModelIdentity(model: "gpt-6.1-sol", serviceTier: "fast", usageShare: 0.15),
                AccountModelIdentity(model: "gpt-6-luna", usageShare: 0.03),
                AccountModelIdentity(model: "gpt-5.6-luna", usageShare: 0.01),
                AccountModelIdentity(model: "codex-auto-review", usageShare: 0.01)]
    }
}

struct DebugPreviewHost: View {
    let store: UsageStore
    let antigravity: AntigravityStore
    let settings: AppSettings

    var body: some View {
        MeterPanelView()
            .environmentObject(store).environmentObject(antigravity).environmentObject(settings)
    }
}

struct DebugAntigravityQuotaLoader: AntigravityQuotaLoading {
    func fetchQuota(executablePath: String) async throws -> AntigravityQuota {
        let now = Date()
        let low = ProcessInfo.processInfo.environment["CODEX_METER_QUOTA_PREVIEW"] == "low"
        return AntigravityQuota(fetchedAt: now, pools: [
            .gemini: [
                .fiveHours: AntigravityBucket(remainingPercent: low ? 18 : 94, resetsAt: now.addingTimeInterval(3 * 3_600)),
                .weekly: AntigravityBucket(remainingPercent: 77, resetsAt: now.addingTimeInterval(4 * 86_400)),
            ],
            .thirdParty: [
                .fiveHours: AntigravityBucket(remainingPercent: 100, resetsAt: nil),
                .weekly: AntigravityBucket(remainingPercent: low ? 11 : 47, resetsAt: now.addingTimeInterval(23 * 3_600)),
            ],
        ])
    }
}

struct DebugAntigravityActivityLoader: AntigravityActivityLoading {
    func fetchActivity() async -> AntigravityActivity {
        let now = Date()
        let calendar = Calendar.current
        let rows = ["Prepare release notes", "Sidebar spacing", "Review import workflow", "Check plugin selection", "Add translations"]
        return AntigravityActivity(
            fetchedAt: now,
            sourceTotals: [.app: .init(conversations: 28, steps: 1_126), .cli: .init(conversations: 17, steps: 546)],
            cacheBytes: 26_500_000,
            stepsByDay: (0..<32).compactMap { offset in
                guard offset % 3 != 2, let day = calendar.date(byAdding: .day, value: -offset, to: now) else { return nil }
                return DailyTokenUsage(date: day, tokens: Int64((offset * 31 + 54) % 289))
            },
            recent: rows.enumerated().map { offset, title in
                AntigravityConversation(id: String(offset), title: title, source: offset < 2 ? .cli : .app,
                                        stepCount: Int64(42 - offset * 7), modifiedAt: now.addingTimeInterval(-Double(offset) * 3_600),
                                        status: "idle", bytes: Int64(8 - offset) * 1_100_000)
            }
        )
    }
}
#endif

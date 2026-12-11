import Foundation
import Testing
@testable import CodexMeter

struct CodexQuotaPresentationTests {
    private func window(_ minutes: Int, used: Double, reset: TimeInterval) -> RateLimitWindow {
        RateLimitWindow(id: String(minutes), bucketID: "codex", bucketName: "Codex",
                        kind: minutes == 300 ? .primary : .secondary, usedPercent: used,
                        windowDurationMinutes: minutes, resetsAt: Date(timeIntervalSince1970: reset))
    }

    private func presentation(_ windows: [RateLimitWindow], balance: String? = "355", unlimited: Bool = false)
        -> CodexQuotaPresentation? {
        let bucket = RateLimitBucket(id: "codex", name: "Codex", planType: nil, hasCredits: nil,
                                     unlimitedCredits: unlimited, creditBalance: balance, windows: windows)
        return CodexQuotaPresentation(snapshot: CodexUsageSnapshot(
            fetchedAt: Date(), account: nil, rateLimitBuckets: [bucket], usageSummary: nil, dailyUsage: []
        ))
    }

    @Test func usesOnlyPositiveBalancesThatDisplayAtLeastOneCent() {
        let primary = window(300, used: 50, reset: 100)
        for balance in [nil, "-100", "0", "0.000001", "0.124"] {
            #expect(presentation([primary], balance: balance) == .subscription)
        }
        let roundedCent = Decimal(126) / 1000
        #expect(presentation([primary], balance: "0.126") == .reserve(.amount(roundedCent)))
        #expect(presentation([primary], balance: "0.25") == .reserve(.amount(Decimal(1) / 4)))
        #expect(presentation([primary], balance: nil, unlimited: true) == .reserve(.unlimited))
        #expect(presentation([], unlimited: true) == nil)
    }

    @Test func selectsExhaustedWindowsAndTheirRecoveryTime() {
        let short = window(300, used: 25, reset: 200)
        let week = window(10_080, used: 30, reset: 300)
        let shortEmpty = window(300, used: 100, reset: 200)
        let weekEmpty = window(10_080, used: 100, reset: 100)
        #expect(presentation([short, week]) == .reserve(.amount(355)))
        #expect(presentation([week], balance: nil) == .subscription)
        #expect(presentation([short, week], balance: nil) == .subscription)

        let cases: [([RateLimitWindow], RateLimitWindow, Date?, RateLimitWindow?, Bool)] = [
            ([shortEmpty], shortEmpty, shortEmpty.resetsAt, nil, false),
            ([weekEmpty], weekEmpty, weekEmpty.resetsAt, nil, false),
            ([shortEmpty, week], shortEmpty, shortEmpty.resetsAt, week, false),
            ([short, weekEmpty], weekEmpty, weekEmpty.resetsAt, nil, false),
            ([shortEmpty, weekEmpty], weekEmpty, shortEmpty.resetsAt, nil, true),
        ]
        for (windows, limiting, reset, remaining, both) in cases {
            #expect(presentation(windows, balance: "0") == .exhausted)
            #expect(presentation(windows, unlimited: true) == .usingCredits(.init(
                balance: .unlimited, limitingWindow: limiting, resetsAt: reset,
                remainingWeekly: remaining, bothExhausted: both
            )))
        }
    }

    @Test(arguments: AppLanguage.allCases)
    func localizesCreditsCopy(language: AppLanguage) {
        for key: RedesignL10n.Key in [.creditBadge, .usingCredits, .reserveCredits, .subscriptionExhausted, .resumeSubscription] {
            #expect(!RedesignL10n.text(key, language: language).isEmpty)
        }
        #expect(!RedesignL10n.exhaustedWindow(window(300, used: 100, reset: 0), language: language).isEmpty)
    }
}

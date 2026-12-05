import Foundation
import Testing
@testable import CodexMeter

struct DailyQuotaUsageTests {
    private func sample(_ date: Date, _ remaining: Double, account: String = "workspace-a",
                        duration: Int = 10_080, resetsAt: Date? = nil, card: String? = nil, cardID: String = "card") -> CodexUsageSnapshot {
        let window = RateLimitWindow(id: "codex-primary", bucketID: "codex", bucketName: "Codex", kind: .primary,
                                     usedPercent: 100 - remaining, windowDurationMinutes: duration, resetsAt: resetsAt)
        let credits = card.map { status in
            RateLimitResetCredits(availableCount: status == "available" ? 1 : 0, credits: [
                RateLimitResetCredit(id: cardID, resetType: "codexRateLimits", status: status,
                                     grantedAt: date.addingTimeInterval(-86400), expiresAt: nil)
            ])
        }
        return CodexUsageSnapshot(fetchedAt: date, account: CodexAccount(type: "chatgpt", email: nil, planType: "pro", accountID: account),
            rateLimitBuckets: [RateLimitBucket(id: "codex", name: "Codex", planType: nil, hasCredits: nil,
                                               unlimitedCredits: nil, creditBalance: nil, windows: [window])],
            usageSummary: nil, dailyUsage: [], resetCredits: credits)
    }

    @Test @MainActor
    func refreshAddsCardSegmentsAndRestoresOnlyTheSameAccountAndWindowAfterRestart() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("meter.sqlite")
        let start = Calendar.current.startOfDay(for: Date())
        let first = sample(start, 82, card: "available")
        let before = sample(start.addingTimeInterval(20), 70)
        let after = sample(start.addingTimeInterval(40), 72, card: "redeemed")
        let loader = SequencedUsageLoader(results: [.success(first), .success(before), .failure(CodexMeterError.timeout)])
        let original = UsageStore(loader: loader, localUsageLoader: FixedLocalUsageLoader(), quotaDatabase: try SQLiteStore(url: url))
        await original.refresh()
        #expect(original.dailyQuota?.total == 0)
        await original.refresh()
        await original.refresh()
        #expect(original.dailyQuota?.total == 12)

        let switched = sample(start.addingTimeInterval(90), 6, account: "workspace-b")
        let fiveHour = sample(start.addingTimeInterval(100), 24, duration: 300)
        let db = try SQLiteStore(url: url)
        let resumed = UsageStore(loader: SequencedUsageLoader(results: [.success(after), .success(after),
            .success(switched), .success(fiveHour), .success(sample(start.addingTimeInterval(120), 71, card: "redeemed"))]),
            localUsageLoader: FixedLocalUsageLoader(), quotaDatabase: db)
        await resumed.refresh()
        #expect(resumed.dailyQuota?.segments.map(\.spent) == [12, 28])
        #expect(resumed.dailyQuota?.segments.last?.reset == .card)
        await resumed.refresh()
        #expect(resumed.dailyQuota?.total == 40)
        await resumed.refresh()
        #expect(resumed.dailyQuota?.total == nil)
        await resumed.refresh()
        #expect(resumed.dailyQuota?.total == nil)
        await resumed.refresh()
        #expect(resumed.dailyQuota?.total == 41)
        #expect(resumed.dailyQuota?.segments.count == 2)
    }

    @Test func localMidnightOnDSTDayExcludesYesterdayAndCleanupStartsAFreshPartialDay() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "America/Los_Angeles"))
        let start = try #require(ISO8601DateFormatter().date(from: "2026-11-01T07:00:00Z"))
        let next = try #require(calendar.date(byAdding: .day, value: 1, to: start))
        #expect(next.timeIntervalSince(start) == 25 * 3600)
        let db = try SQLiteStore()
        func record(_ at: Date, _ left: Double) throws -> DailyQuotaUsage? {
            try db.recordDailyQuota(sample(at, left), now: at, calendar: calendar)
        }
        _ = try record(start.addingTimeInterval(-10), 99)
        let justOpened = start.addingTimeInterval(30)
        let firstRead = try db.recordDailyQuota(sample(justOpened, 88, account: "just-opened"),
            requestedAt: justOpened, now: justOpened, calendar: calendar)
        #expect(firstRead?.isLowerBound == true && firstRead?.total == nil)
        let morning = start.addingTimeInterval(9 * 3600)
        #expect(try record(morning, 80)?.total == nil)
        let partial = try #require(try record(next.addingTimeInterval(-1), 68))
        #expect(partial.isLowerBound && partial.total == 12)
        let boundary = try #require(try db.recordDailyQuota(sample(next.addingTimeInterval(3), 62),
            requestedAt: next.addingTimeInterval(0.05), now: next.addingTimeInterval(3), calendar: calendar))
        #expect(!boundary.isLowerBound && boundary.total == 0)
        #expect(try db.recordDailyQuota(sample(next.addingTimeInterval(-1), 20), now: next, calendar: calendar) == nil)
        #expect(try db.rows("SELECT COUNT(*) FROM daily_quota")[0][0].int == 1)
        let cutoff = next.addingTimeInterval(300)
        try db.cleanUsage(before: cutoff)
        #expect(try record(next, 62) == nil)
        #expect(try record(cutoff.addingTimeInterval(5), 60)?.total == nil)
    }

    @Test func observedRecoveryCanBeConfirmedLaterWithoutCountingItTwice() throws {
        let day = Calendar.current.startOfDay(for: Date())
        let db = try SQLiteStore()
        func read(_ seconds: TimeInterval, _ left: Double, card: String? = nil, reset: TimeInterval? = nil) throws -> DailyQuotaUsage {
            let at = day.addingTimeInterval(seconds)
            let value = sample(at, left, resetsAt: reset.map { day.addingTimeInterval($0) }, card: card)
            return try #require(try db.recordDailyQuota(value, now: at))
        }
        _ = try read(0, 90, card: "available", reset: 600)
        _ = try read(100, 16)
        let uncertain = try read(200, 92)
        #expect(uncertain.segments.last?.reset == .unknown && uncertain.isLowerBound)
        let confirmed = try read(250, 76, card: "redeemed", reset: 600)
        #expect(confirmed.segments.count == 2 && confirmed.total == 98)
        #expect(confirmed.segments.last?.reset == .card)
        let scheduled = try read(650, 94, card: "redeemed", reset: 600)
        #expect(scheduled.segments.last?.reset == .scheduled && scheduled.total == 104)
        #expect(try read(660, 94, reset: 7000).segments.count == 3)
        #expect(try read(640, 10).total == 104)
    }

    @Test(arguments: [100.0, 97.0])
    func startingTheWeeklyTimerAfterAFullRecoveryKeepsOneReset(firstReading: Double) throws {
        let day = Calendar.current.startOfDay(for: Date())
        let db = try SQLiteStore()
        func read(_ seconds: TimeInterval, _ left: Double, windowStart: TimeInterval) throws -> DailyQuotaUsage {
            let at = day.addingTimeInterval(seconds)
            let deadline = day.addingTimeInterval(windowStart + 7 * 86400)
            return try #require(try db.recordDailyQuota(sample(at, left, resetsAt: deadline), now: at))
        }

        _ = try read(0, 0, windowStart: -86400)
        _ = try read(100, 100, windowStart: 100)
        _ = try read(200, 100, windowStart: 100)
        _ = try read(300, firstReading, windowStart: 290)
        let usage = try read(400, 97, windowStart: 290)
        #expect(usage.segments.map(\.reset) == [nil, .unknown])
        #expect(usage.segments.last?.start == day.addingTimeInterval(100))
        #expect(usage.segments.last?.end == day.addingTimeInterval(400))
        #expect(usage.total == 3 && !usage.isLowerBound)
    }

    @Test func restoringOldSegmentsJoinsFullBalanceReadingsAndPreservesConfirmedResets() throws {
        let db = try SQLiteStore()
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = .gmt
        let at = Date(timeIntervalSinceReferenceDate: 100)
        let reading = sample(at, 100)
        _ = try db.recordDailyQuota(reading, now: at, calendar: utc)
        let saved = Data("""
            {"day":0,"availableCards":{},"segments":[
              {"start":0,"end":10,"opening":0,"remaining":0},
              {"start":20,"end":30,"opening":100,"remaining":100,"reset":"unknown"},
              {"start":40,"end":50,"opening":100,"remaining":100,"reset":"unknown"},
              {"start":60,"end":70,"opening":97,"remaining":97,"reset":"unknown"},
              {"start":80,"end":90,"opening":100,"remaining":100,"reset":"card"},
              {"start":95,"end":100,"opening":100,"remaining":100,"reset":"scheduled"}]}
            """.utf8)
        try db.execute("UPDATE daily_quota SET state=?", [.blob(saved)])

        let restored = try #require(try db.recordDailyQuota(reading, now: at, calendar: utc))
        try #require(restored.segments.map(\.reset) == [nil, .unknown, .card, .scheduled])
        #expect(restored.segments.map(\.spent) == [0, 3, 0, 0])
        #expect(restored.segments[1].start == Date(timeIntervalSinceReferenceDate: 20))
        #expect(restored.segments[1].end == Date(timeIntervalSinceReferenceDate: 70))
        #expect(restored.total == 3 && !restored.isLowerBound)
    }

    @Test func cardStatusCanArriveBeforeTheBalanceWithoutCountingOldUsageAgain() throws {
        let db = try SQLiteStore()
        let day = Calendar.current.startOfDay(for: Date())
        func read(_ seconds: TimeInterval, _ left: Double, _ status: String, id: String = "card") throws -> DailyQuotaUsage {
            let at = day.addingTimeInterval(seconds)
            return try #require(try db.recordDailyQuota(sample(at, left, card: status, cardID: id), now: at))
        }
        _ = try read(0, 82, "available")
        _ = try read(10, 70, "redeeming")
        let pending = try read(20, 70, "redeemed")
        #expect(pending.total == 12 && pending.pendingCardAt != nil)
        #expect(try read(30, 70, "redeemed").total == 12)
        let updated = try read(40, 96, "redeemed")
        #expect(updated.pendingCardAt == nil && updated.segments.map(\.spent) == [12, 4])
        #expect(try read(50, 72, "redeemed").total == 40)
        _ = try read(60, 68, "available", id: "second-card")
        let twice = try read(70, 20, "redeemed", id: "second-card")
        #expect(twice.segments.map(\.spent) == [12, 32, 80] && twice.total == 124)
    }
}

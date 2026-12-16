import AppKit
import Foundation
import Testing
@testable import CodexMeter

struct AntigravityTests {
    @Test
    func parsesTwoPoolsAndIgnoresFullWindowEpochs() throws {
        let result = try AntigravityQuotaParser.parse(Data("""
        {"status":"SUCCESS","command":{"name":"usage","data":{"groups":[
          {"name":"Gemini Models","buckets":[
            {"id":"gemini-weekly","window":"weekly","remaining_fraction":0.15,"reset_time":"2026-12-13T04:19:46.123Z"},
            {"id":"gemini-5h","window":"5h","remaining_fraction":0.999,"reset_time":"2026-12-08T12:32:35Z"}]},
          {"name":"Claude and GPT models","buckets":[
            {"id":"3p-weekly","window":"weekly","remaining_fraction":1,"reset_time":"1970-01-01T00:00:00Z"},
            {"id":"3p-5h","window":"5h","remaining_fraction":0.42,"reset_time":"1970-01-01T00:00:00Z"}]},
          {"name":"Future pool","buckets":[
            {"id":"other-5h","window":"5h","remaining_fraction":0}]}
        ]}}}
        """.utf8))

        #expect(result.pools.count == 2)
        #expect(result[.gemini, .weekly]?.resetsAt != nil)
        #expect(result[.gemini, .fiveHours] == AntigravityBucket(remainingPercent: 100, resetsAt: nil))
        #expect(result[.thirdParty, .fiveHours] == AntigravityBucket(remainingPercent: 42, resetsAt: nil))
        #expect(result[.thirdParty, .weekly] == AntigravityBucket(remainingPercent: 100, resetsAt: nil))
        #expect(result.lowestWindow(in: .gemini)?.window == .weekly)
        #expect(result.lowestWindow(in: .thirdParty)?.window == .fiveHours)
        #expect(result.lowestRemaining == 15)
        #expect(result.preferredRemaining == 15)
        let geminiHigher = AntigravityQuota(fetchedAt: Date(), pools: [
            .gemini: [.fiveHours: AntigravityBucket(remainingPercent: 48, resetsAt: nil),
                      .weekly: AntigravityBucket(remainingPercent: 65, resetsAt: nil)],
            .thirdParty: [.weekly: AntigravityBucket(remainingPercent: 47, resetsAt: nil)],
        ])
        #expect(geminiHigher.preferredRemaining == 48)
        let thirdPartyOnly = AntigravityQuota(fetchedAt: Date(), pools: [
            .thirdParty: [.weekly: AntigravityBucket(remainingPercent: 47, resetsAt: nil)],
        ])
        #expect(thirdPartyOnly.preferredRemaining == 47)
        #expect(throws: AntigravityQuotaError.commandFailed) {
            try AntigravityQuotaParser.parse(Data(#"{"status":"ERROR"}"#.utf8))
        }
    }

    @Test
    func readsLiveAndClosedWALDatabasesAndDeduplicatesValidSessions() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("Antigravity.Activity.\(UUID())")
        defer { try? FileManager.default.removeItem(at: root) }
        func create(_ source: AntigravitySource, rows: [(String, String, Int64)]) throws -> SQLiteStore {
            let folder = root.appendingPathComponent(source.folder)
            let database = try SQLiteStore(url: folder.appendingPathComponent("conversation_summaries.db"))
            try database.execute("""
                CREATE TABLE conversation_summaries (conversation_id TEXT PRIMARY KEY, title TEXT,
                step_count INTEGER, last_modified_time DATETIME, status TEXT)
                """)
            let cache = folder.appendingPathComponent("conversations")
            try FileManager.default.createDirectory(at: cache, withIntermediateDirectories: true)
            for (id, modified, count) in rows {
                try database.execute("INSERT INTO conversation_summaries VALUES (?,?,?,?,?)",
                                     [.text(id), .text("Sample"), .integer(count), .text(modified), .text("idle")])
                try Data(repeating: 0, count: Int(count)).write(to: cache.appendingPathComponent(id + ".db"))
            }
            return database
        }
        let desktop = try create(.app, rows: [
            ("same", "2026-12-07 18:30:00.258141+00:00", 3),
            ("desktop", "2026-12-08T01:00:00Z", 9),
            ("invalid", "0001-01-01 00:00:00+00:00", 100),
        ])
        func createClosedCLI() throws {
            let cli = try create(.cli, rows: [
                ("same", "2026-12-07 18:31:00.450941+00:00", 12),
                ("cli", "2026-12-06 11:00:00+00:00", 4),
            ])
            try cli.execute("PRAGMA wal_checkpoint(TRUNCATE)")
        }
        try createClosedCLI()
        let closedWal = root.appendingPathComponent("antigravity-cli/conversation_summaries.db-wal")
        if FileManager.default.fileExists(atPath: closedWal.path) {
            // Apple SQLite can retain sidecars even after the last connection closes.
            try #require(closedWal.resourceValues(forKeys: [.fileSizeKey]).fileSize == 0)
            let shm = root.appendingPathComponent("antigravity-cli/conversation_summaries.db-shm")
            try FileManager.default.removeItem(at: closedWal)
            if FileManager.default.fileExists(atPath: shm.path) { try FileManager.default.removeItem(at: shm) }
        }
        #expect(!FileManager.default.fileExists(atPath: closedWal.path))
        let now = try #require(ISO8601DateFormatter().date(from: "2026-12-08T09:00:00Z"))
        var local = Calendar(identifier: .gregorian)
        local.timeZone = try #require(TimeZone(identifier: "Asia/Taipei"))
        let activity = AntigravityActivityReader(directory: root).read(at: now, calendar: local)
        #expect(activity.failedSources.isEmpty)
        #expect(activity.conversationCount == 3)
        #expect(activity.stepCount == 25)
        #expect(activity.sourceTotals[.cli]?.steps == 16)
        #expect(activity.sourceTotals[.app]?.conversations == 1)
        #expect(activity.stepsByDay.last?.tokens == 21)
        #expect(activity.recent.map(\.id) == ["desktop", "same", "cli"])
        #expect(activity.recent[1].bytes == 12)
        #expect(activity.cacheBytes == 128)
        #expect(!FileManager.default.fileExists(atPath: closedWal.path))
        #expect(try desktop.rows("SELECT COUNT(*) FROM conversation_summaries")[0][0].int == 3)
    }

    @Test
    func smoothsReboundsWithinTheSameCycle() throws {
        let day = Date(timeIntervalSinceReferenceDate: 0)
        let start = day.addingTimeInterval(17 * 3_600 + 43 * 60)
        let deadline = day.addingTimeInterval(20 * 3_600 + 32 * 60 + 35)
        var usage = AntigravityWindowUsage(day: day)
        usage.record(AntigravityBucket(remainingPercent: 67.7, resetsAt: deadline), at: start, atMidnight: false)
        #expect(usage.total == nil)

        for (index, remaining) in [62.2, 63.0, 58.8, 59.6].enumerated() {
            let date = start.addingTimeInterval(Double(index + 1) * 60)
            let reported = index == 3 ? deadline.addingTimeInterval(120) : deadline
            usage.record(AntigravityBucket(remainingPercent: remaining, resetsAt: reported), at: date, atMidnight: false)
        }
        #expect(usage.cycles.last?.lowest == 58.8)

        let end = start.addingTimeInterval(69 * 60)
        usage.record(AntigravityBucket(remainingPercent: 55.8, resetsAt: deadline), at: end, atMidnight: false)
        #expect(usage.cycles.count == 1)
        let cycle = try #require(usage.cycles.first)
        #expect(cycle.start == start && cycle.end == end)
        #expect(cycle.reboundCount == 2)
        #expect(!cycle.hasScheduledReset && !cycle.hasUnknownReset)
        #expect(cycle.resetAt == deadline && cycle.resetFrom == nil)
        #expect(cycle.lowest == 55.8)
        let total = try #require(usage.total)
        #expect(abs(total - 11.9) < 1e-9)
        #expect(usage.missedMidnight && usage.isLowerBound)
    }

    @Test
    func migratesV5AndTracksIndependentWindowsAcrossResetsAndCleanup() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("Antigravity.Quota.\(UUID())")
        defer { try? FileManager.default.removeItem(at: root) }
        let databaseURL = root.appendingPathComponent("meter.sqlite")
        do {
            let old = try SQLiteStore(url: databaseURL)
            try old.execute("DROP TABLE antigravity_quota_readings")
            try old.execute("PRAGMA user_version=5")
            try old.setData(Data([1, 2]), namespace: "fixture", key: "existing")
        }
        let calendar = UsageCalendar.calendar
        let day = calendar.startOfDay(for: Date())
        let usage: AntigravityDailyUsage
        do {
            let database = try SQLiteStore(url: databaseURL)
            #expect(try database.data(namespace: "fixture", key: "existing") == Data([1, 2]))
            #expect(try database.rows("PRAGMA user_version")[0][0].int == 6)
            func read(_ minute: Double, gemini: Double, resetMinute: Double, weekly: Double) throws -> AntigravityDailyUsage {
                let date = day.addingTimeInterval(minute * 60)
                return try database.recordAntigravityQuota(AntigravityQuota(fetchedAt: date, pools: [
                    .gemini: [.fiveHours: AntigravityBucket(remainingPercent: gemini, resetsAt: day.addingTimeInterval(resetMinute * 60))],
                    .thirdParty: [.fiveHours: AntigravityBucket(remainingPercent: 100, resetsAt: nil),
                                  .weekly: AntigravityBucket(remainingPercent: weekly, resetsAt: nil)],
                ]), requestedAt: minute == 0.1 ? day : date, calendar: calendar)
            }
            let midnight = try read(0.1, gemini: 90, resetMinute: 301, weekly: 58)
            #expect(midnight[.gemini, .fiveHours]?.total == 0)
            _ = try read(240, gemini: 70, resetMinute: 301, weekly: 50)
            _ = try read(306, gemini: 92, resetMinute: 301, weekly: 47)
            _ = try read(307, gemini: 94, resetMinute: 301, weekly: 47)
            _ = try read(308, gemini: 90, resetMinute: 605, weekly: 47)
            usage = try read(312, gemini: 86, resetMinute: 605, weekly: 47)
        }
        let gemini = try #require(usage[.gemini, .fiveHours])
        #expect(gemini.total == 34)
        #expect(gemini.cycles.map(\.hasScheduledReset) == [false, true])
        #expect(gemini.cycles.last?.resetFrom == day.addingTimeInterval(301 * 60))
        #expect(gemini.cycles.last?.resetAt == day.addingTimeInterval(605 * 60))
        #expect(gemini.cycles.last?.opening == 100 && gemini.cycles.last?.reboundCount == 1)
        #expect(!gemini.isLowerBound)
        #expect(usage[.thirdParty, .fiveHours]?.total == 0)
        #expect(usage[.thirdParty, .weekly]?.total == 11)

        do {
            let reopened = try SQLiteStore(url: databaseURL)
            #expect(try reopened.antigravityDailyUsage(at: day, calendar: calendar) == usage)
            #expect(try reopened.latestAntigravityQuota()?.lowestRemaining == 47)
            #expect(try reopened.antigravityDailyUsage(at: day.addingTimeInterval(86_400), calendar: calendar).pools.isEmpty)
            try reopened.cleanUsage(before: day.addingTimeInterval(308 * 60))
        }
        let database = try SQLiteStore(url: databaseURL)
        let cleaned = try database.antigravityDailyUsage(at: day, calendar: calendar)
        #expect(cleaned[.gemini, .fiveHours]?.total == 4)
        #expect(cleaned[.gemini, .fiveHours]?.isLowerBound == true)
        #expect(try database.storageInfo().dailyRows == 1)
        try database.cleanUsage(before: .distantFuture)
        #expect(try database.latestAntigravityQuota() == nil)
        #expect(try database.data(namespace: "fixture", key: "existing") == Data([1, 2]))
    }

    @Test @MainActor
    func switchesAgentsAndKeepsQuotaFailuresFromBlockingLocalAndCodexData() async throws {
        let appearance = NSApplication.shared.appearance
        defer { NSApplication.shared.appearance = appearance }
        let preferences = SQLitePreferences(database: try SQLiteStore())
        preferences.set(["quota", "tokenActivity", "creditsBalance", "monthlyUsage"], forKey: "dashboardSectionOrder")
        let settings = AppSettings(defaults: preferences, launchAtLoginManager: AgentTestStartup(), codexLifecycleManager: AgentTestStartup())
        #expect(settings.menuBarAgents == [.codex])
        #expect(Array(settings.panelOrder(for: .codex).prefix(3)) == [.codexQuota, .codexToday, .codexAssets])
        settings.menuBarSource = .both
        settings.agyExecutablePath = "/example/agy"
        settings.selectAgent(.antigravity)
        settings.movePanelCard(.antigravitySessions, to: .antigravityQuota, for: .antigravity)
        settings.setPanelCardVisible(.antigravitySpent, false)
        #expect(settings.activeAgent == .antigravity)
        #expect(settings.menuBarAgents == [.codex, .antigravity])
        settings.antigravityEnabled = false
        settings.selectAgent(.antigravity)
        #expect(settings.activeAgent == .codex)
        #expect(settings.menuBarAgents == [.codex])
        settings.antigravityEnabled = true
        let restored = AppSettings(defaults: preferences, launchAtLoginManager: AgentTestStartup(), codexLifecycleManager: AgentTestStartup())
        #expect(restored.menuBarAgents == [.codex, .antigravity])
        #expect(restored.agyExecutablePath == "/example/agy")
        #expect(restored.panelOrder(for: .antigravity).first == .antigravitySessions)
        #expect(!restored.isPanelCardVisible(.antigravitySpent))

        let (replies, continuation) = AsyncStream<Result<AntigravityQuota, AntigravityQuotaError>>.makeStream()
        let (started, startedContinuation) = AsyncStream<Void>.makeStream()
        let codex = UsageStore(loader: FastCodexFixture(), localUsageLoader: FastTokenFixture(), settings: settings)
        let antigravity = AntigravityStore(settings: settings,
            quotaLoader: ControlledQuotaFixture(replies: replies, started: startedContinuation),
            activityLoader: FastActivityFixture())
        let refresh = Task { await refreshAgents([antigravity, codex], enabled: settings.enabledAgents) }
        var start = started.makeAsyncIterator()
        _ = await start.next()
        let deadline = Date().addingTimeInterval(2)
        while (!codex.hasLoadedRemoteSnapshot || antigravity.activity == nil) && Date() < deadline {
            try await Task.sleep(for: .milliseconds(5))
        }
        #expect(antigravity.isRefreshing)
        #expect(codex.hasLoadedRemoteSnapshot)
        #expect(antigravity.activity?.sourceTotals[.cli]?.conversations == 1)
        continuation.yield(.failure(.commandFailed))
        await refresh.value
        #expect(antigravity.quotaError == .commandFailed)
        #expect(!antigravity.isRefreshing)
        #expect(antigravity.activity?.conversationCount == 1)
        #expect(codex.refreshErrorMessage == nil)

        let retry = Task { await antigravity.refreshQuota() }
        _ = await start.next()
        #expect(antigravity.quotaError == .commandFailed)
        let recovered = AntigravityQuota(fetchedAt: Date(), pools: [
            .gemini: [.weekly: AntigravityBucket(remainingPercent: 67, resetsAt: nil)]
        ])
        continuation.yield(.success(recovered))
        continuation.finish()
        startedContinuation.finish()
        await retry.value
        #expect(antigravity.quota == recovered)
        #expect(antigravity.quotaError == nil)
    }
}

private struct AgentTestStartup: LaunchAtLoginManaging, CodexLifecycleManaging {
    func setEnabled(_ isEnabled: Bool) throws {}
}

private struct ControlledQuotaFixture: AntigravityQuotaLoading {
    let replies: AsyncStream<Result<AntigravityQuota, AntigravityQuotaError>>
    let started: AsyncStream<Void>.Continuation

    func fetchQuota(executablePath: String) async throws -> AntigravityQuota {
        started.yield(())
        var iterator = replies.makeAsyncIterator()
        guard let reply = await iterator.next() else { throw CancellationError() }
        return try reply.get()
    }
}

private struct FastActivityFixture: AntigravityActivityLoading {
    func fetchActivity() async -> AntigravityActivity {
        AntigravityActivity(fetchedAt: Date(), sourceTotals: [.cli: .init(conversations: 1, steps: 5)])
    }
}

private struct FastTokenFixture: LocalTokenUsageLoading {
    func usage(at now: Date) async -> LocalTokenUsageSnapshot {
        LocalTokenUsageSnapshot(today: .zero, lifetime: nil)
    }
}

private struct FastCodexFixture: CodexUsageLoading {
    func fetchSnapshot() async throws -> CodexUsageSnapshot {
        CodexUsageSnapshot(fetchedAt: Date(), account: nil, rateLimitBuckets: [], usageSummary: nil, dailyUsage: [])
    }
}

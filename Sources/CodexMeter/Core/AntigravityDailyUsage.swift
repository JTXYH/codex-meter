import Foundation

struct AntigravityWindowUsage: Equatable, Sendable {
    struct Cycle: Equatable, Identifiable, Sendable {
        let start: Date
        var end: Date
        let opening: Double
        var latest: Double
        var lowest: Double
        var resetAt: Date?
        let resetFrom: Date?
        let hasScheduledReset: Bool
        let hasUnknownReset: Bool
        var reboundCount = 0

        var id: Date { start }
        var spent: Double { max(0, opening - latest) }
    }

    private static let deadlineTolerance: TimeInterval = 120

    let day: Date
    private(set) var cycles: [Cycle] = []
    private(set) var missedMidnight = true

    init(day: Date) { self.day = day }

    var total: Double? {
        guard let first = cycles.first, let last = cycles.last,
              !missedMidnight || first.start < last.end else { return nil }
        return cycles.reduce(0) { $0 + $1.spent }
    }

    var isLowerBound: Bool {
        missedMidnight || cycles.contains { $0.hasUnknownReset && $0.opening < 100 }
    }

    mutating func record(_ bucket: AntigravityBucket, at date: Date, atMidnight: Bool) {
        let remaining = bucket.remainingPercent
        let previous = cycles.last
        guard (0...100).contains(remaining), previous.map({ $0.end < date }) ?? true else { return }

        let openingAfterReset = previous.flatMap { scheduledOpening(for: bucket, after: $0, at: date) }
        let unknownReset = previous.map {
            $0.resetAt == nil && bucket.resetsAt == nil
                && ((remaining >= 99.9 && $0.latest < 99.9) || remaining >= $0.latest + 15)
        } ?? false

        if let previous, openingAfterReset == nil, !unknownReset {
            let index = cycles.count - 1
            cycles[index].end = date
            cycles[index].latest = remaining
            cycles[index].lowest = min(previous.lowest, remaining)
            if previous.resetAt == nil {
                cycles[index].resetAt = nextDeadline(bucket.resetsAt, after: previous.resetFrom, at: date)
            }
            if remaining > previous.latest + 0.01 { cycles[index].reboundCount += 1 }
            return
        }

        if previous == nil { missedMidnight = !atMidnight }
        let start = previous == nil && atMidnight ? day : date
        let resetFrom = openingAfterReset == nil ? nil : previous?.resetAt
        cycles.append(Cycle(start: start, end: date, opening: openingAfterReset ?? remaining,
                            latest: remaining, lowest: remaining,
                            resetAt: nextDeadline(bucket.resetsAt, after: resetFrom, at: date), resetFrom: resetFrom,
                            hasScheduledReset: openingAfterReset != nil, hasUnknownReset: unknownReset))
    }

    private func scheduledOpening(for bucket: AntigravityBucket, after previous: Cycle, at date: Date) -> Double? {
        guard let deadline = previous.resetAt else { return nil }
        let remaining = bucket.remainingPercent
        let delay = bucket.resetsAt?.timeIntervalSince(deadline) ?? 0
        if date >= deadline, remaining > previous.latest || bucket.resetsAt == nil || delay > Self.deadlineTolerance {
            return 100
        }
        if delay > 300 {
            return remaining >= previous.latest ? 100 : remaining
        }
        if bucket.resetsAt == nil, remaining >= 99.9, previous.latest < 99.9 {
            return 100
        }
        return nil
    }

    private func nextDeadline(_ reported: Date?, after resetFrom: Date?, at date: Date) -> Date? {
        // A poll can still report the previous deadline after the balance resets.
        guard let reported, let resetFrom, date >= resetFrom,
              reported.timeIntervalSince(resetFrom) <= Self.deadlineTolerance else { return reported }
        return nil
    }
}

struct AntigravityDailyUsage: Equatable, Sendable {
    let day: Date
    private(set) var pools: [AntigravityPool: [AntigravityWindow: AntigravityWindowUsage]] = [:]

    subscript(_ pool: AntigravityPool, _ window: AntigravityWindow) -> AntigravityWindowUsage? {
        pools[pool]?[window]
    }

    mutating func record(_ bucket: AntigravityBucket, pool: AntigravityPool, window: AntigravityWindow,
                         at date: Date, atMidnight: Bool) {
        let day = self.day
        pools[pool, default: [:]][window, default: AntigravityWindowUsage(day: day)]
            .record(bucket, at: date, atMidnight: atMidnight)
    }
}

extension SQLiteStore {
    func recordAntigravityQuota(_ quota: AntigravityQuota, requestedAt: Date,
                                calendar: Calendar = .current) throws -> AntigravityDailyUsage {
        let day = calendar.startOfDay(for: quota.fetchedAt)
        try transaction {
            let cutoff = try retentionCutoff ?? .distantPast
            if quota.fetchedAt >= cutoff, requestedAt >= cutoff, calendar.isDate(requestedAt, inSameDayAs: day) {
                let midnight = day >= cutoff && (0..<1).contains(requestedAt.timeIntervalSince(day))
                    && (0..<60).contains(quota.fetchedAt.timeIntervalSince(requestedAt))
                for (pool, windows) in quota.pools {
                    for (window, bucket) in windows {
                        try execute("""
                            INSERT OR IGNORE INTO antigravity_quota_readings
                            (day,pool,quota_window,observed_at,remaining,reset_at,at_midnight) VALUES(?,?,?,?,?,?,?)
                            """, [.real(day.timeIntervalSinceReferenceDate), .text(pool.rawValue), .text(window.rawValue),
                                  .real(quota.fetchedAt.timeIntervalSinceReferenceDate), .real(bucket.remainingPercent),
                                  bucket.resetsAt.map { .real($0.timeIntervalSinceReferenceDate) } ?? .null,
                                  .integer(midnight ? 1 : 0)])
                    }
                }
            }
        }
        return try antigravityDailyUsage(at: quota.fetchedAt, calendar: calendar)
    }

    func antigravityDailyUsage(at date: Date, calendar: Calendar = .current) throws -> AntigravityDailyUsage {
        let day = calendar.startOfDay(for: date)
        var usage = AntigravityDailyUsage(day: day)
        let next = calendar.date(byAdding: .day, value: 1, to: day) ?? .distantFuture
        let data = try rows("""
            SELECT pool,quota_window,observed_at,remaining,reset_at,at_midnight,day
            FROM antigravity_quota_readings WHERE observed_at >= ? AND observed_at < ? ORDER BY observed_at
            """, [.real(day.timeIntervalSinceReferenceDate), .real(next.timeIntervalSinceReferenceDate)])

        for row in data {
            guard let (pool, window, date, bucket) = Self.antigravityReading(row) else { continue }
            usage.record(bucket, pool: pool, window: window, at: date,
                         atMidnight: row[5].int == 1 && row[6].double == day.timeIntervalSinceReferenceDate)
        }
        return usage
    }

    func latestAntigravityQuota() throws -> AntigravityQuota? {
        let data = try rows("""
            SELECT pool,quota_window,observed_at,remaining,reset_at FROM antigravity_quota_readings
            WHERE observed_at = (SELECT MAX(observed_at) FROM antigravity_quota_readings)
            """)
        var pools: [AntigravityPool: [AntigravityWindow: AntigravityBucket]] = [:]
        var fetchedAt: Date?
        for row in data {
            guard let (pool, window, date, bucket) = Self.antigravityReading(row) else { continue }
            pools[pool, default: [:]][window] = bucket
            fetchedAt = date
        }
        return fetchedAt.map { AntigravityQuota(fetchedAt: $0, pools: pools) }
    }

    private static func antigravityReading(_ row: [Value]) -> (AntigravityPool, AntigravityWindow, Date, AntigravityBucket)? {
        guard let pool = row[0].string.flatMap(AntigravityPool.init(rawValue:)),
              let window = row[1].string.flatMap(AntigravityWindow.init(rawValue:)),
              (0...100).contains(row[3].double) else { return nil }
        let reset: Date? = if case .null = row[4] { nil } else { Date(timeIntervalSinceReferenceDate: row[4].double) }
        return (pool, window, Date(timeIntervalSinceReferenceDate: row[2].double),
                AntigravityBucket(remainingPercent: row[3].double, resetsAt: reset))
    }
}

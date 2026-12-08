import CryptoKit
import Foundation

/// One local day, one account and the same quota window as the menu-bar ring.
struct DailyQuotaUsage: Codable, Equatable, Sendable {
    enum Reset: String, Codable { case card, scheduled, unknown }

    struct Segment: Codable, Equatable, Identifiable {
        let start: Date
        var end: Date
        var opening: Double
        var remaining: Double
        var reset: Reset?
        var scheduledResetAt: Date?
        var id: Date { start }
        var spent: Double { opening - remaining }
    }

    let day: Date
    private(set) var segments: [Segment] = []
    private(set) var pendingCardAt: Date?
    private var deadline: Date?
    // A capped/missing card list is not evidence that the card was used.
    private var availableCards: [String: Date] = [:]

    init(day: Date) { self.day = day }

    fileprivate init(restoring data: Data) throws {
        self = try JSONDecoder().decode(Self.self, from: data)
        // Older versions split a full balance when its timer moved. Keep the
        // original recovery time and include any spending in the joined segment.
        segments = segments.reduce(into: []) { joined, segment in
            if segment.reset == .unknown, let last = joined.indices.last, joined[last].remaining == 100 {
                joined[last].end = segment.end
                joined[last].remaining = segment.remaining
            } else {
                joined.append(segment)
            }
        }
    }

    var missedMidnight: Bool { segments.first?.start != day }

    var total: Double? {
        guard let first = segments.first, let last = segments.last,
              !missedMidnight || first.start < last.end else { return nil }
        return segments.reduce(0) { $0 + $1.spent }
    }

    var isLowerBound: Bool {
        missedMidnight || segments.contains { $0.reset == .unknown && $0.opening < 100 }
    }

    mutating func record(at date: Date, window: RateLimitWindow, credits: RateLimitResetCredits?, readAtMidnight: Bool) {
        let previous = segments.last
        guard window.usedPercent.isFinite, (0...100).contains(window.usedPercent),
              previous.map({ $0.end < date }) ?? true else { return }
        let remaining = window.remainingPercent
        var reset = previous.flatMap { resetInWindow(window, after: $0, at: date) }
        if let seen = newlyRedeemedCard(credits, previousRead: previous?.end, at: date) {
            // Card details can arrive one poll after the balance recovered. Attach
            // the confirmation to that segment instead of opening a second one.
            if reset == nil, let index = segments.lastIndex(where: {
                $0.start >= seen && $0.reset != nil && $0.reset != .card
            }) {
                segments[index].reset = .card
                segments[index].scheduledResetAt = nil
                segments[index].opening = 100
            } else {
                pendingCardAt = date
            }
        }
        // A card can be marked redeemed before the server updates the balance.
        // Keep the last total until the balance or the quota window catches up.
        if pendingCardAt != nil, let previous, reset != nil || remaining != previous.remaining || remaining == 100 {
            reset = .card
            pendingCardAt = nil
        }
        if previous == nil || reset != nil {
            // Full Codex resets restore 100%. An unexplained rise establishes
            // only the balance actually observed on the next successful read.
            let opening = reset == .card || reset == .scheduled ? 100 : remaining
            let start = previous == nil && readAtMidnight ? day : date
            segments.append(Segment(start: start, end: date, opening: opening, remaining: remaining,
                                    reset: reset, scheduledResetAt: reset == .scheduled ? deadline : nil))
        } else {
            let last = segments.count - 1
            segments[last].end = date
            segments[last].remaining = remaining
        }
        if let next = window.resetsAt, next > date { deadline = next }
        else if reset != nil { deadline = nil }
    }

    private func resetInWindow(_ window: RateLimitWindow, after previous: Segment, at date: Date) -> Reset? {
        let recovered = window.remainingPercent > previous.remaining
        if let deadline, date >= deadline, recovered || (window.resetsAt ?? deadline) > deadline {
            return .scheduled
        }
        if recovered { return .unknown }
        // A full quota can acquire a new deadline on first use. Its first spend
        // belongs to the same segment even if the timer and balance change together.
        if previous.remaining < 100, let next = window.resetsAt, let deadline, next != deadline,
           let minutes = window.windowDurationMinutes, minutes > 0 {
            let start = next.addingTimeInterval(-Double(minutes) * 60)
            if previous.end < start && start <= date { return .unknown }
        }
        return nil
    }

    private mutating func newlyRedeemedCard(_ credits: RateLimitResetCredits?, previousRead: Date?, at date: Date) -> Date? {
        var lastSeen: Date?
        for card in credits?.credits ?? [] where card.resetType == "codexRateLimits" {
            switch card.status {
            case "available", "redeeming": availableCards[card.id] = date
            case "redeemed":
                var seen = availableCards.removeValue(forKey: card.id)
                if let previousRead, card.grantedAt > previousRead, card.grantedAt <= date { seen = card.grantedAt }
                if let seen { lastSeen = max(lastSeen ?? seen, seen) }
            default: break
            }
        }
        return previousRead == nil ? nil : lastSeen
    }
}

extension SQLiteStore {
    /// The transaction also serializes two refreshes from separate app instances.
    func recordDailyQuota(_ snapshot: CodexUsageSnapshot, requestedAt: Date? = nil,
                          now: Date? = nil, calendar: Calendar = .current) throws -> DailyQuotaUsage? {
        guard let account = snapshot.account,
              account.accountID?.isEmpty == false || account.email?.isEmpty == false,
              let window = snapshot.quotaCardPrimaryWindow, (0...100).contains(window.usedPercent)
        else { return nil }
        let key = [account.usageIdentity, account.planType ?? "", window.bucketID,
                   window.windowDurationMinutes.map(String.init) ?? window.id]
        let scope = Data(SHA256.hash(data: try JSONEncoder().encode(key)))
        let day = calendar.startOfDay(for: snapshot.fetchedAt)
        let bindings: [Value] = [.real(day.timeIntervalSinceReferenceDate), .blob(scope)]
        return try transaction {
            guard calendar.isDate(snapshot.fetchedAt, inSameDayAs: now ?? Date()) else { return nil }
            let cutoff = try retentionCutoff ?? .distantPast
            guard snapshot.fetchedAt >= cutoff else { return nil }
            try execute("DELETE FROM daily_quota WHERE day <> ?", [bindings[0]])
            let data = try rows("SELECT state FROM daily_quota WHERE day=? AND scope=?", bindings).first?.first?.data
            var usage = try data.map(DailyQuotaUsage.init(restoring:)) ?? DailyQuotaUsage(day: day)
            if let last = usage.segments.last, last.end >= snapshot.fetchedAt { return usage }
            // Allow normal RPC latency for the midnight request, including a poll
            // queued behind an in-flight refresh. A late or cleared reading is partial.
            let readAtMidnight = day >= cutoff && requestedAt.map {
                (0..<1).contains($0.timeIntervalSince(day)) && (0..<60).contains(snapshot.fetchedAt.timeIntervalSince($0))
            } == true
            usage.record(at: snapshot.fetchedAt, window: window, credits: snapshot.resetCredits, readAtMidnight: readAtMidnight)
            try execute("""
                INSERT INTO daily_quota(day,scope,state) VALUES(?,?,?)
                ON CONFLICT(day,scope) DO UPDATE SET state=excluded.state
                """, bindings + [.blob(try JSONEncoder().encode(usage))])
            return usage
        }
    }
}

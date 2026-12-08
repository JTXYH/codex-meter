import Foundation
import Testing
@testable import CodexMeter

struct ResetCreditsCardTests {
    private func date(_ string: String) -> Date { ISO8601DateFormatter().date(from: string)! }
    private func card(_ id: String, expiresAt: Date?, resetType: String = "codexRateLimits",
                      title: String? = nil, description: String? = nil) -> RateLimitResetCredit {
        RateLimitResetCredit(id: id, resetType: resetType, status: "available",
                             grantedAt: date("2026-10-01T00:00:00Z"), expiresAt: expiresAt,
                             title: title, description: description)
    }

    @Test
    func countStaysAuthoritativeWhenTheDetailListIsMissingOrIncomplete() {
        let absent = ResetCreditsPresentation(credits: nil, language: .simplifiedChinese)
        #expect(absent.count == nil)
        #expect(absent.groups.isEmpty)
        let countOnly = ResetCreditsPresentation(credits: .init(availableCount: 5, credits: nil), language: .simplifiedChinese)
        #expect(countOnly.count == 5)
        #expect(countOnly.groups.isEmpty)
        let partial = ResetCreditsPresentation(credits: .init(availableCount: 5, credits: [
            card("second", expiresAt: date("2026-11-06T23:22:24Z")),
            card("first", expiresAt: date("2026-10-29T18:50:24Z")),
        ]), language: .simplifiedChinese)
        #expect(partial.count == 5)
        #expect(partial.missingCount == 3)
        #expect(partial.groups.count == 1)
        #expect(partial.groups[0].rows.map(\.id) == ["first", "second"])
        let empty = ResetCreditsPresentation(credits: .init(availableCount: 0, credits: []), language: .simplifiedChinese)
        #expect(empty.count == 0)
        #expect(empty.groups.isEmpty)
    }

    @Test
    func localExpiryCrossesDaysAndYearsWithoutUsingTheUsageCalendar() {
        let credits = RateLimitResetCredits(availableCount: 2, credits: [
            card("day", expiresAt: date("2026-10-29T18:50:24Z")),
            card("year", expiresAt: date("2026-12-31T16:05:00Z")),
        ])
        let value = ResetCreditsPresentation(credits: credits, language: .simplifiedChinese,
                                            now: date("2026-10-16T00:00:00Z"), timeZone: TimeZone(identifier: "Asia/Taipei")!)
        let rows = value.groups.flatMap(\.rows)
        #expect(rows[0].date == "10 月 30 日")
        #expect(rows[0].time == "02:50")
        #expect(rows[1].date == "2027 年 1 月 1 日")
        #expect(rows[1].time == "00:05")
        #expect(rows[0].accessibilityDate.contains("GMT+8"))
        #expect(rows[0].accessibilityDate.contains("2026"))

        let daylightSaving = ResetCreditsPresentation(credits: credits, language: .english,
                                                     now: date("2026-10-16T00:00:00Z"), timeZone: TimeZone(identifier: "America/Los_Angeles")!)
        #expect(daylightSaving.groups[0].rows[0].accessibilityDate.contains("GMT−7"))
        #expect(daylightSaving.groups[0].rows[1].accessibilityDate.contains("GMT−8"))
        #expect(daylightSaving.groups[0].rows[0].time == "11:50")
    }

    @Test
    func unknownCardTypesUseServerCopyAndNullExpiryNeverInventsADate() {
        let credits = RateLimitResetCredits(availableCount: 2, credits: [
            card("full", expiresAt: date("2026-10-29T18:50:24Z")),
            card("future", expiresAt: nil, resetType: "futureType", title: "Special reset", description: "A different limit"),
        ])
        let value = ResetCreditsPresentation(credits: credits, language: .english)
        #expect(value.groups.count == 2)
        #expect(value.groups[0].title == "Full reset")
        #expect(value.groups[1].title == "Special reset")
        #expect(value.groups[1].detail == "A different limit")
        #expect(value.groups[1].rows[0].date == "Never expires")
        #expect(value.groups[1].rows[0].time == nil)
        #expect(value.groups[1].rows[0].index == "02")
    }

}

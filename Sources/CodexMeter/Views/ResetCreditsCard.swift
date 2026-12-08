import SwiftUI

struct ResetCreditsPresentation {
    struct Row: Identifiable {
        let id: String
        let index: String
        let date: String
        let time: String?
        let accessibilityDate: String
    }
    struct Group: Identifiable {
        let id: String
        let resetType: String
        let title: String
        let detail: String?
        var rows: [Row]
    }
    let count: Int?
    let missingCount: Int
    let groups: [Group]

    init(credits: RateLimitResetCredits?, language: AppLanguage, now: Date = Date(), timeZone: TimeZone = .current) {
        count = credits?.availableCount
        let cards = (count ?? 0) > 0 ? (credits?.availableCards ?? []) : []
        missingCount = max(0, (count ?? 0) - cards.count)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        func formatter(_ template: String) -> DateFormatter {
            let formatter = DateFormatter()
            formatter.locale = language.locale
            formatter.calendar = calendar
            formatter.timeZone = timeZone
            formatter.setLocalizedDateFormatFromTemplate(template)
            return formatter
        }
        let shortDate = formatter("MMMd")
        let fullDate = formatter("yMMMd")
        if language == .simplifiedChinese || language == .traditionalChinese {
            shortDate.dateFormat = "M 月 d 日"
            fullDate.dateFormat = "yyyy 年 M 月 d 日"
        }
        let clock = formatter("HHmm")
        clock.dateFormat = "HH:mm"

        var result: [Group] = []
        for (index, card) in cards.enumerated() {
            let title: String
            let detail: String?
            if card.resetType == "codexRateLimits" {
                title = ResetCreditsL10n.text(.fullReset, language: language)
                detail = ResetCreditsL10n.text(.fullResetScope, language: language)
            } else {
                title = Self.nonempty(card.title) ?? ResetCreditsL10n.text(.unknownType, language: language)
                detail = Self.nonempty(card.description)
            }
            let row: Row
            if let date = card.expiresAt {
                let dateFormatter = calendar.isDate(date, equalTo: now, toGranularity: .year) ? shortDate : fullDate
                row = Row(id: card.id, index: String(format: "%02d", index + 1), date: dateFormatter.string(from: date),
                          time: clock.string(from: date),
                          accessibilityDate: "\(fullDate.string(from: date)) \(clock.string(from: date)) \(Self.offsetLabel(seconds: timeZone.secondsFromGMT(for: date))) \(ResetCreditsL10n.text(.expires, language: language))")
            } else {
                let never = ResetCreditsL10n.text(.neverExpires, language: language)
                row = Row(id: card.id, index: String(format: "%02d", index + 1), date: never, time: nil, accessibilityDate: never)
            }
            // Contiguous groups preserve expiry order even if different card types are interleaved.
            if result.last?.resetType == card.resetType && result.last?.title == title && result.last?.detail == detail {
                result[result.count - 1].rows.append(row)
            } else {
                result.append(Group(id: card.id, resetType: card.resetType, title: title, detail: detail, rows: [row]))
            }
        }
        groups = result
    }

    private static func nonempty(_ value: String?) -> String? {
        guard let value = value?.trimmingCharacters(in: .whitespacesAndNewlines), !value.isEmpty else { return nil }
        return value
    }
    private static func offsetLabel(seconds: Int) -> String {
        let minutes = abs(seconds) / 60
        if minutes == 0 { return "GMT" }
        let suffix = minutes % 60 == 0 ? "\(minutes / 60)" : String(format: "%d:%02d", minutes / 60, minutes % 60)
        return "GMT\(seconds < 0 ? "−" : "+")\(suffix)"
    }
}

struct CodexAssetsCard: View {
    @EnvironmentObject private var settings: AppSettings
    let snapshot: CodexUsageSnapshot?

    var body: some View {
        let language = settings.language
        let cards = ResetCreditsPresentation(credits: snapshot?.resetCredits, language: language)
        let balance = snapshot?.creditsBalance ?? .unavailable
        PanelCard {
            VStack(alignment: .leading, spacing: 9) {
                PanelCardHeading(title: AgentL10n.text(.assets, language))
                HStack(spacing: 8) {
                    if settings.showCreditsBalanceCard {
                        PanelMetric(title: L10n.text(.creditsBalance, language: language),
                                    value: balance == .unavailable ? "—" : MeterFormatters.credits(balance, language: language),
                                    size: 18, padding: 10)
                            .meterTypography(for: .creditsBalance)
                    }
                    if settings.showResetCreditsCard {
                        PanelMetric(title: ResetCreditsL10n.text(.title, language: language),
                                    value: cards.count.map { "\($0) " + ResetCreditsL10n.text(.available, language: language) } ?? "—",
                                    size: 18, padding: 10, accented: true)
                            .meterTypography(for: .resetCredits)
                    }
                }
                if settings.showResetCreditsCard {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(cards.groups) { group in
                            ForEach(group.rows) { row in
                                resetRow(row)
                                    .help(([row.accessibilityDate, group.title] + [group.detail].compactMap { $0 }).joined(separator: "\n"))
                            }
                        }
                        if cards.missingCount > 0 {
                            Text(ResetCreditsL10n.missingDetails(cards.missingCount, language: language))
                                .meterText(.detail, size: 10).foregroundStyle(Color.meterSecondary)
                        } else if cards.count == 0 || cards.count == nil {
                            Text(ResetCreditsL10n.text(cards.count == 0 ? .emptyTitle : .unavailableTitle, language: language))
                                .meterText(.detail, size: 10).foregroundStyle(Color.meterSecondary)
                        }
                    }.meterTypography(for: .resetCredits)
                }
            }
        }.accessibilityIdentifier("codex-assets-card")
    }

    private func resetRow(_ row: ResetCreditsPresentation.Row) -> some View {
        HStack(spacing: 8) {
            PanelBadge(text: row.index, tone: .brand)
            Text(row.date).meterText(.title, size: 11)
            Spacer(minLength: 0)
            if let time = row.time {
                Text(time + " " + ResetCreditsL10n.text(.expires, language: settings.language))
                    .meterText(.detail, size: 10, monospaced: true).foregroundStyle(Color.meterSecondary)
                    .multilineTextAlignment(.trailing)
            }
        }
        .padding(.horizontal, 10).padding(.vertical, 7)
        .background(Color.meterControl, in: RoundedRectangle(cornerRadius: 9))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(row.index + " · " + row.accessibilityDate)
    }
}

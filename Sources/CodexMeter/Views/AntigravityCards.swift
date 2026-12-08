import SwiftUI

struct AntigravityQuotaCard: View {
    @EnvironmentObject private var store: AntigravityStore
    @EnvironmentObject private var settings: AppSettings

    private var language: AppLanguage { settings.language }

    var body: some View {
        PanelCard(hero: true) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 7) {
                    Text(AgentL10n.text(.geminiQuota, language)).meterText(.title, size: 13, weight: .semibold)
                    if let quota = store.quota {
                        let summary = status(for: .gemini, quota: quota)
                        PanelBadge(text: AgentL10n.text(summary.key, language), tone: summary.tone)
                    }
                    Spacer(minLength: 0)
                    Text("Antigravity")
                        .meterText(.detail, size: 10.5).foregroundStyle(Color.meterSecondary)
                }
                .lineLimit(1).minimumScaleFactor(0.75)
                if let quota = store.quota {
                    HStack(spacing: 8) {
                        geminiTile(.fiveHours, bucket: quota[.gemini, .fiveHours])
                        geminiTile(.weekly, bucket: quota[.gemini, .weekly])
                    }
                    PanelRule()
                    claudeStrip(quota)
                }
                if let error = store.quotaError {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(AgentL10n.quotaError(error, language))
                            .meterText(.detail, size: 11).foregroundStyle(Color.meterSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                        Button(L10n.text(.retry, language: language)) { Task { await store.refreshQuota() } }
                            .buttonStyle(SettingsButtonStyle(kind: .link))
                            .fixedSize()
                    }
                } else if store.quota == nil {
                    VStack(spacing: 9) {
                        ProgressView().controlSize(.small).tint(AgentKind.antigravity.accent)
                        Text(AgentL10n.text(.readingQuota, language))
                            .meterText(.detail, size: 11).foregroundStyle(Color.meterSecondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                }
            }
        }.accessibilityIdentifier("antigravity-quota-card")
    }

    private func geminiTile(_ window: AntigravityWindow, bucket: AntigravityBucket?) -> some View {
        let brand = AgentKind.antigravity
        let shape = RoundedRectangle(cornerRadius: 12)
        let accented = window == .fiveHours
        let full = bucket?.isFull == true
        let percent = panelPercent(bucket?.remainingPercent)
        let hasPercent = percent.hasSuffix("%")
        return VStack(alignment: .leading, spacing: 7) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(AgentL10n.window(window, language))
                    .meterText(.detail, size: 10.5, weight: .semibold)
                    .foregroundStyle(Color.meterSecondary)
                Spacer(minLength: 4)
                Text(full ? AgentL10n.text(.untouched, language) : resetTime(bucket?.resetsAt))
                    .meterText(.detail, size: 10, weight: full ? .semibold : .regular, monospaced: !full)
                    .foregroundStyle(full ? Color.meterSuccess : Color.meterSecondary)
                    .help(resetHelp(bucket))
            }
            .lineLimit(1).minimumScaleFactor(0.7)
            HStack(alignment: .firstTextBaseline, spacing: 1) {
                Text(hasPercent ? String(percent.dropLast()) : percent)
                    .meterText(.value, size: 27, weight: .bold, monospaced: true)
                    .tracking(-1.1)
                    .foregroundStyle(isLow(bucket) ? Color.meterDanger : Color.meterPrimary)
                if hasPercent {
                    Text("%")
                        .meterText(.detail, size: 13, weight: .semibold)
                        .foregroundStyle(Color.meterSecondary)
                }
            }
            .lineLimit(1).minimumScaleFactor(0.75)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(percent)
            PanelBar(percent: bucket?.remainingPercent, brand: .antigravity, height: 6.5)
        }
        .padding(.horizontal, 11).padding(.vertical, 10)
        .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
        .background {
            shape.fill(Color.meterControl)
                .overlay {
                    if accented { shape.fill(brand.accentSoft.opacity(0.55)) }
                }
        }
        .overlay {
            shape.strokeBorder(accented ? brand.accent.opacity(0.24) : Color.meterBorder)
                .allowsHitTesting(false)
        }
        .accessibilityElement(children: .combine)
    }

    private func status(for pool: AntigravityPool, quota: AntigravityQuota) -> (key: AgentL10n.Key, tone: PanelBadge.Tone) {
        let fiveHours = quota[pool, .fiveHours]
        let weekly = quota[pool, .weekly]
        if isLow(fiveHours) || isLow(weekly) { return (.low, .warning) }
        if fiveHours?.isFull == true { return (.full, .ok) }
        if fiveHours != nil || weekly != nil { return (.available, .brand) }
        return (.noReading, .neutral)
    }

    private func isLow(_ bucket: AntigravityBucket?) -> Bool {
        (bucket?.remainingPercent ?? 100) < 30
    }

    private func claudeStrip(_ quota: AntigravityQuota) -> some View {
        let title = AntigravityPool.thirdParty.title
        let fiveHours = quota[.thirdParty, .fiveHours]
        let weekly = quota[.thirdParty, .weekly]
        let details = AntigravityWindow.allCases.map { window in
            let bucket = quota[.thirdParty, window]
            let label = AgentL10n.window(window, language)
            return "\(label) \(panelPercent(bucket?.remainingPercent)) · \(resetHelp(bucket))"
        }.joined(separator: "\n")
        return HStack(spacing: 6) {
            Circle().fill(isLow(fiveHours) || isLow(weekly) ? Color.meterDanger : Color.meterTertiary)
                .frame(width: 6, height: 6)
            Text(title)
                .meterText(.detail, size: 11, weight: .semibold)
                .foregroundStyle(Color.meterSecondary)
            Spacer(minLength: 4)
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                claudeMetric("5h", bucket: fiveHours)
                Text("·")
                    .meterText(.detail, size: 11).foregroundStyle(Color.meterTertiary)
                claudeMetric(AgentL10n.window(.weekly, language), bucket: weekly)
                if let weekly, !weekly.isFull, let date = weekly.resetsAt {
                    Text(shortDate(date))
                        .meterText(.detail, size: 10, monospaced: true)
                        .foregroundStyle(Color.meterSecondary)
                }
            }
        }
        .lineLimit(1).minimumScaleFactor(0.7)
        .contentShape(Rectangle())
        .help(title + "\n" + details)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(details)
    }

    private func claudeMetric(_ label: String, bucket: AntigravityBucket?) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text(label)
                .meterText(.detail, size: 11).foregroundStyle(Color.meterSecondary)
            Text(panelPercent(bucket?.remainingPercent))
                .meterText(.value, size: 11, weight: .bold, monospaced: true)
                .foregroundStyle(isLow(bucket) ? Color.meterDanger : Color.meterPrimary)
        }
    }

    private func resetHelp(_ bucket: AntigravityBucket?) -> String {
        bucket?.isFull == true ? AgentL10n.text(.untouched, language) : RedesignL10n.reset(bucket?.resetsAt, language: language)
    }

    private func resetTime(_ date: Date?) -> String {
        guard let date else { return "—" }
        let day = Calendar.current.isDateInToday(date) ? RedesignL10n.text(.today, language: language) : shortDate(date)
        return day + " " + RedesignL10n.clock(date, language: language)
    }

    private func shortDate(_ date: Date) -> String {
        let calendar = Calendar.current
        return date.formatted(Date.FormatStyle(locale: language.locale, calendar: calendar, timeZone: calendar.timeZone)
            .month(.defaultDigits).day())
    }
}

struct AntigravitySpentCard: View {
    @EnvironmentObject private var store: AntigravityStore
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Binding var expandedPools: Set<AntigravityPool>

    private var language: AppLanguage { settings.language }

    private var usage: AntigravityDailyUsage? {
        guard store.dailyUsage?.day == Calendar.current.startOfDay(for: Date()) else { return nil }
        return store.dailyUsage
    }

    var body: some View {
        let today = usage
        PanelCard {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 7) {
                    Text(AgentL10n.text(.consumption, language)).meterText(.title, size: 13, weight: .semibold)
                    PanelBadge(text: AgentL10n.text(.tracking, language)).help(AgentL10n.text(.midnight, language))
                    Spacer(minLength: 0)
                    Text(AgentL10n.text(.cycleSmoothing, language))
                        .meterText(.detail, size: 10).foregroundStyle(Color.meterSecondary)
                }
                .lineLimit(1).minimumScaleFactor(0.75)
                .padding(.bottom, 3)
                ForEach(AntigravityPool.allCases) { pool in
                    poolSummary(pool, usage: today)
                    if expandedPools.contains(pool) {
                        ForEach(AntigravityWindow.allCases) { window in
                            AntigravityCycleDetails(window: window, usage: today?[pool, window], language: language)
                        }
                    }
                }
            }
        }.accessibilityIdentifier("antigravity-spent-card")
    }

    private func poolSummary(_ pool: AntigravityPool, usage: AntigravityDailyUsage?) -> some View {
        let primary = pool == .gemini
        let expanded = expandedPools.contains(pool)
        let shape = RoundedRectangle(cornerRadius: 10)
        let brand = AgentKind.antigravity
        let fiveHours = total(usage?[pool, .fiveHours])
        let weekly = total(usage?[pool, .weekly])
        let weeklyLabel = AgentL10n.window(.weekly, language)
        return Button {
            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.18)) {
                if expanded { expandedPools.remove(pool) }
                else { expandedPools.insert(pool) }
            }
        } label: {
            HStack(spacing: 7) {
                Text(pool.title)
                    .meterText(.title, size: primary ? 12 : 11, weight: primary ? .bold : .semibold)
                    .foregroundStyle(primary ? Color.meterPrimary : Color.meterSecondary)
                Spacer(minLength: 0)
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    summaryMetric("5h", value: fiveHours, highlighted: primary)
                    Text("·").meterText(.detail, size: 11).foregroundStyle(Color.meterTertiary)
                    summaryMetric(weeklyLabel, value: weekly)
                }
                Image(systemName: expanded ? "chevron.up" : "chevron.down")
                    .font(.system(size: 8, weight: .semibold))
                    .foregroundStyle(Color.meterTertiary)
                    .accessibilityHidden(true)
            }
            .lineLimit(1).minimumScaleFactor(0.75)
            .padding(.horizontal, 10).padding(.vertical, 8)
            .background {
                shape.fill(Color.meterControl).overlay {
                    if primary {
                        shape.fill(brand.accentSoft.opacity(0.45))
                            .overlay { shape.strokeBorder(brand.accent.opacity(0.20), lineWidth: 1) }
                    }
                }
            }
            .contentShape(shape)
        }
        .buttonStyle(PanelPressStyle())
        .help(DailyQuotaL10n.text(.detail, language))
        .accessibilityLabel(pool.title + " · " + AgentL10n.text(.consumption, language))
        .accessibilityValue("\(AgentL10n.window(.fiveHours, language)) \(fiveHours) · \(weeklyLabel) \(weekly)")
        .accessibilityIdentifier("antigravity-spent-\(pool.rawValue)")
    }

    private func summaryMetric(_ title: String, value: String, highlighted: Bool = false) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 3) {
            Text(title).meterText(.detail, size: 11).foregroundStyle(Color.meterSecondary)
            Text(value)
                .meterText(.value, size: highlighted ? 13 : 11, weight: .bold, monospaced: true)
                .foregroundStyle(highlighted ? AgentKind.antigravity.accent : Color.meterPrimary)
        }
    }

    private func total(_ usage: AntigravityWindowUsage?) -> String {
        guard let usage, let total = usage.total else { return "—" }
        // Correct for subtraction noise before rounding a lower bound down (e.g. 67.96 − 67.56).
        return DailyQuotaL10n.percent(usage.isLowerBound ? total + 1e-9 : total, language, lowerBound: usage.isLowerBound)
    }
}

private struct AntigravityCycleDetails: View {
    let window: AntigravityWindow
    let usage: AntigravityWindowUsage?
    let language: AppLanguage

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(AgentL10n.window(window, language)).meterText(.title, size: 11, weight: .semibold)
            if let usage, !usage.cycles.isEmpty {
                let showsSpent = usage.total != nil
                ForEach(usage.cycles) { cycle in
                    if cycle.hasScheduledReset || cycle.hasUnknownReset {
                        let label = AgentL10n.text(cycle.hasScheduledReset ? .cycleReset : .unknownCycleReset, language)
                        PanelBadge(text: label + " · " + time(cycle.resetFrom ?? cycle.start, on: usage.day), tone: .brand)
                    }
                    cycleRow(cycle, on: usage.day, showsSpent: showsSpent)
                }
                let rebounds = usage.cycles.reduce(0) { $0 + $1.reboundCount }
                if rebounds > 0 {
                    let count = rebounds.formatted(.number.locale(language.locale))
                    Text(String(format: AgentL10n.text(.cycleRebounds, language), count))
                        .meterText(.detail, size: 9.5).foregroundStyle(Color.meterTertiary)
                }
            } else {
                Text(AgentL10n.text(.noReading, language))
                    .meterText(.detail, size: 10).foregroundStyle(Color.meterSecondary)
            }
        }
        .padding(.horizontal, 10).padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.meterControl, in: RoundedRectangle(cornerRadius: 10))
    }

    private func cycleRow(_ cycle: AntigravityWindowUsage.Cycle, on day: Date, showsSpent: Bool) -> some View {
        let start = time(cycle.start, on: day)
        let end = time(cycle.end, on: day)
        let range = start == end ? start : start + " – " + end
        let balances = "\(percent(cycle.opening)) → \(percent(cycle.latest))"
        let lowest = cycle.lowest < cycle.latest - 0.15
            ? " · " + String(format: AgentL10n.text(.cycleLow, language), percent(cycle.lowest)) : ""
        return HStack(alignment: .top, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(range).meterText(.title, size: 11, weight: .semibold, monospaced: true)
                Text(balances + lowest)
                    .meterText(.detail, size: 10, monospaced: true).foregroundStyle(Color.meterSecondary)
            }
            Spacer(minLength: 0)
            VStack(alignment: .trailing, spacing: 2) {
                Text(showsSpent ? percent(cycle.spent) : "—")
                    .meterText(.value, size: 13, weight: .bold, monospaced: true)
                if let deadline = cycle.resetAt {
                    Text(String(format: AgentL10n.text(.cycleUntil, language), time(deadline, on: day)))
                        .meterText(.detail, size: 9.5).foregroundStyle(Color.meterTertiary)
                }
            }
        }
        .lineLimit(1).minimumScaleFactor(0.75)
        .accessibilityElement(children: .combine)
    }

    private func percent(_ value: Double) -> String { DailyQuotaL10n.percent(value, language) }

    private func time(_ date: Date, on day: Date) -> String {
        let clock = RedesignL10n.clock(date, language: language)
        guard !Calendar.current.isDate(date, inSameDayAs: day) else { return clock }
        return date.formatted(.dateTime.month(.defaultDigits).day().locale(language.locale)) + " " + clock
    }
}

struct AntigravityActivityCard: View {
    @EnvironmentObject private var store: AntigravityStore
    @EnvironmentObject private var settings: AppSettings

    var body: some View {
        let language = settings.language
        PanelCard {
            VStack(alignment: .leading, spacing: 9) {
                HStack(spacing: 7) {
                    Text(AgentL10n.text(.localActivity, language)).meterText(.title, size: 13, weight: .semibold)
                    Spacer(minLength: 0)
                    HStack(spacing: 5) {
                        Circle().fill(AgentKind.antigravity.accent).frame(width: 6, height: 6)
                        Text(AgentL10n.text(.localReadOnly, language))
                            .meterText(.detail, size: 10).foregroundStyle(Color.meterSecondary)
                    }
                }
                if let activity = store.activity, !activity.sourceTotals.isEmpty {
                    HStack(spacing: 8) {
                        PanelMetric(title: AgentL10n.text(.totalSessions, language), value: number(activity.conversationCount))
                        PanelMetric(title: AgentL10n.text(.totalSteps, language), value: number(activity.stepCount))
                        PanelMetric(title: AgentL10n.text(.cacheSize, language), value: bytes(activity.cacheBytes))
                    }
                    .padding(.horizontal, 11).padding(.vertical, 9)
                    .background(Color.meterControl, in: RoundedRectangle(cornerRadius: 10))
                    ForEach(AntigravitySource.allCases) { source in
                        if !activity.failedSources.contains(source) { sourceRow(source, activity: activity) }
                    }
                    if !activity.failedSources.isEmpty { note(.partialLocal) }
                    PanelHeatmap(values: activity.stepsByDay, date: activity.fetchedAt, calendar: .current, showsSteps: true)
                } else {
                    note(store.activity.map { $0.failedSources.isEmpty ? .localMissing : .localFailed } ?? .updating)
                }
            }
        }.accessibilityIdentifier("antigravity-activity-card")
    }

    private func sourceRow(_ source: AntigravitySource, activity: AntigravityActivity) -> some View {
        let language = settings.language
        let stats = activity.sourceTotals[source] ?? .init()
        let ratio = activity.stepCount > 0 ? Double(stats.steps) / Double(activity.stepCount) : 0
        return PanelModelRow(
            name: source == .app ? AgentL10n.text(.desktop, language) : "Antigravity CLI",
            detail: AgentL10n.text(.totalSessions, language) + " · " + number(stats.conversations),
            share: ratio
        ) {
            Text(steps(stats.steps, language))
                .help(panelPercent(ratio * 100))
        }
    }

    private func number<T: BinaryInteger>(_ count: T) -> String {
        Int64(count).formatted(.number.locale(settings.language.locale))
    }

    private func note(_ key: AgentL10n.Key) -> some View {
        Text(AgentL10n.text(key, settings.language))
            .meterText(.detail, size: 11).foregroundStyle(Color.meterSecondary)
    }

    private func bytes(_ value: Int64) -> String {
        value.formatted(.byteCount(style: .file).locale(settings.language.locale))
    }
}

struct AntigravitySessionsCard: View {
    @EnvironmentObject private var store: AntigravityStore
    @EnvironmentObject private var settings: AppSettings

    var body: some View {
        let language = settings.language
        let records = store.activity?.recent ?? []
        PanelCard {
            VStack(alignment: .leading, spacing: 9) {
                PanelCardHeading(title: AgentL10n.text(.sessions, language))
                if records.isEmpty {
                    let key: AgentL10n.Key = if let activity = store.activity {
                        !activity.failedSources.isEmpty && activity.sourceTotals.isEmpty ? .localFailed : .noSessions
                    } else { .updating }
                    Text(AgentL10n.text(key, language))
                        .meterText(.detail, size: 11).foregroundStyle(Color.meterSecondary)
                } else {
                    VStack(spacing: 6) {
                        ForEach(records) { row($0) }
                    }
                }
            }
        }.accessibilityIdentifier("antigravity-sessions-card")
    }

    private func row(_ session: AntigravityConversation) -> some View {
        let language = settings.language
        let title = session.title.isEmpty ? AgentL10n.text(.untitled, language) : session.title
        let time = session.modifiedAt.formatted(.dateTime.month(.abbreviated).day().hour().minute().locale(language.locale))
        return HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title).meterText(.title, size: 11.5, weight: .semibold).lineLimit(1).help(title)
                HStack(spacing: 6) {
                    PanelBadge(text: session.source.rawValue, tone: session.source == .cli ? .brand : .neutral)
                    Text(steps(session.stepCount, language) + " · " + time)
                        .meterText(.detail, size: 9.5).foregroundStyle(Color.meterSecondary)
                        .lineLimit(1).minimumScaleFactor(0.74)
                }
            }
            Spacer(minLength: 0)
            Text(session.bytes.map { $0.formatted(.byteCount(style: .file).locale(language.locale)) } ?? "—")
                .meterText(.value, size: 10.5, weight: .semibold, monospaced: true)
                .foregroundStyle(Color.meterSecondary)
                .fixedSize()
        }
        .padding(.horizontal, 10).padding(.vertical, 8)
        .background(Color.meterControl, in: RoundedRectangle(cornerRadius: 10))
        .accessibilityElement(children: .combine)
    }
}

private func steps(_ count: Int64, _ language: AppLanguage) -> String {
    let unit: String = if count == 1, language == .english { "step" }
        else if count == 1, language == .spanish { "paso" }
        else { AgentL10n.text(.steps, language) }
    return count.formatted(.number.locale(language.locale)) + " " + unit
}

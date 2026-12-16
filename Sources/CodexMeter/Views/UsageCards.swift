import SwiftUI

struct CodexAccountLine: View {
    @EnvironmentObject private var settings: AppSettings
    let account: CodexAccount
    @Binding var emailRevealed: Bool

    var body: some View {
        let email = account.email ?? ""
        let plan = account.planType?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !email.isEmpty || !plan.isEmpty {
            HStack(spacing: 8) {
                if !email.isEmpty { emailButton(email) }
                Spacer(minLength: 0)
                if !plan.isEmpty {
                    PanelBadge(text: plan.uppercased(), tone: .brand)
                        .lineLimit(1)
                        .layoutPriority(1)
                }
            }
        }
    }

    private func emailButton(_ email: String) -> some View {
        let value = emailRevealed ? email : EmailPrivacy.masked(email)
        let label = L10n.text(emailRevealed ? .hideEmail : .showEmail, language: settings.language)
        return Button { emailRevealed.toggle() } label: {
            HStack(spacing: 5) {
                Text(value).lineLimit(1).truncationMode(.middle)
                Image(systemName: emailRevealed ? "eye.slash" : "eye").accessibilityHidden(true)
            }
            .meterText(.detail, size: 12, weight: .medium)
            .foregroundStyle(Color.meterSecondary)
            .contentShape(Rectangle())
        }
        .buttonStyle(PanelPressStyle(radius: 4))
        .help(emailRevealed ? email : label)
        .accessibilityLabel(label)
        .accessibilityValue(value)
        .accessibilityIdentifier("panel-email")
    }
}

struct CodexQuotaCard: View {
    @EnvironmentObject private var store: UsageStore
    @EnvironmentObject private var settings: AppSettings
    @Binding var emailRevealed: Bool

    var body: some View {
        let snapshot = store.snapshot
        let presentation = CodexQuotaPresentation(snapshot: snapshot)
        let active = presentation?.active
        PanelCard(glass: true, hero: active != nil, heroWash: .amberWash, heroRing: .amberRing) {
            VStack(alignment: .leading, spacing: 8) {
                if let account = snapshot?.account {
                    CodexAccountLine(account: account, emailRevealed: $emailRevealed)
                }
                if let active {
                    activeBalance(active)
                } else if let window = snapshot?.quotaCardPrimaryWindow {
                    windowBody(window)
                    if let weekly = snapshot?.quotaCardSecondaryWindow { weeklyStrip(weekly) }
                    if case .reserve(let balance) = presentation {
                        reserveStrip(balance)
                    }
                } else {
                    unavailable
                }
            }
        }
        .meterTypography(for: .quota)
        .accessibilityIdentifier("codex-quota-card")
    }

    private func activeBalance(_ active: CodexQuotaPresentation.ActiveCredits) -> some View {
        let language = settings.language
        let amount = MeterFormatters.credits(active.balance, language: language)
        let status = RedesignL10n.text(.usingCredits, language: language)
        let reset = RedesignL10n.reset(active.resetsAt, language: language)
        let exhausted = active.bothExhausted
            ? RedesignL10n.text(.subscriptionExhausted, language: language)
            : RedesignL10n.exhaustedWindow(active.limitingWindow, language: language)
        let limit = HStack(spacing: 5) {
            Circle().fill(Color.amberAccent).frame(width: 6, height: 6).accessibilityHidden(true)
            Text(exhausted + " · 0%").meterText(.detail, size: 11, weight: .semibold)
        }
        let recovery = HStack(spacing: 5) {
            if let weekly = active.remainingWeekly {
                Text(RedesignL10n.text(.weeklyRemaining, language: language) + " " + panelPercent(weekly.remainingPercent))
                    .meterText(.detail, size: 11, weight: .semibold)
                Text(RedesignL10n.reset(weekly.resetsAt, language: language, includeTime: false))
                    .meterText(.detail, size: 10)
                    .help(RedesignL10n.reset(weekly.resetsAt, language: language))
            } else {
                Text(RedesignL10n.text(.resumeSubscription, language: language)).meterText(.detail, size: 10.5)
            }
        }

        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .bottom, spacing: 10) {
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    if case .amount = active.balance {
                        Text("$").meterText(.value, size: 18, weight: .semibold).foregroundStyle(Color.amberAccent)
                        Text(amount.dropFirst()).meterText(.value, size: 35, weight: .bold).tracking(-1.2)
                    } else {
                        Text(amount).meterText(.value, size: 30, weight: .bold)
                    }
                }.foregroundStyle(Color.amberText)
                Spacer(minLength: 0)
                VStack(alignment: .trailing, spacing: 3) {
                    Text(status).meterText(.title, size: 12, weight: .semibold)
                    Text(reset).meterText(.detail, size: 10.5).foregroundStyle(Color.meterSecondary)
                }
            }
            .lineLimit(1).minimumScaleFactor(0.6)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(status)
            .accessibilityValue([amount, exhausted, reset].joined(separator: ", "))

            ViewThatFits(in: .horizontal) {
                HStack(spacing: 5) {
                    limit.fixedSize()
                    Spacer(minLength: 0)
                    recovery.fixedSize()
                }
                VStack(alignment: .leading, spacing: 4) {
                    limit
                    recovery.padding(.leading, 11)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .foregroundStyle(Color.amberText)
            .padding(.vertical, 8).padding(.horizontal, 11)
            .background(Color.amberStripBackground, in: RoundedRectangle(cornerRadius: 10))
            .overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(Color.amberStripBorder, lineWidth: 1) }
            .accessibilityElement(children: .combine)
        }
    }

    private func reserveStrip(_ balance: CreditBalance) -> some View {
        let label = RedesignL10n.text(.reserveCredits, language: settings.language)
        let amount = MeterFormatters.credits(balance, language: settings.language)
        return HStack(spacing: 7) {
            Text(label).meterText(.detail, size: 11).foregroundStyle(Color.meterSecondary)
            Spacer(minLength: 0)
            Text(amount).meterText(.value, size: 15, weight: .bold)
        }
        .lineLimit(1).minimumScaleFactor(0.65)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue(amount)
    }

    private func windowBody(_ window: RateLimitWindow) -> some View {
        let language = settings.language
        let percent = window.remainingPercent
        let label = MeterFormatters.quotaRemainingTitle(for: window, language: language)
        let figure = HStack(alignment: .firstTextBaseline, spacing: 2) {
            Text(panelPercent(percent).dropLast())
                .meterText(.value, size: 44, weight: .bold)
                .tracking(-2)
                .foregroundStyle(percent < 30 ? Color.meterDanger : Color.meterPrimary)
            Text("%").meterText(.detail, size: 15, weight: .semibold).foregroundStyle(Color.meterSecondary)
            Text(label).meterText(.detail, size: 12.5, weight: .medium)
                .foregroundStyle(Color.meterSecondary)
                .padding(.leading, 5)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue(panelPercent(percent))
        let status = Text(settings.quotaStatusMessages.text(for: QuotaStatus(remainingPercent: percent), language: language))
            .meterText(.title, size: 13, weight: .semibold)
        let reset = Text(RedesignL10n.reset(window.resetsAt, language: language))
            .meterText(.detail, size: 10.5).foregroundStyle(Color.meterSecondary)
        return VStack(alignment: .leading, spacing: 6) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .bottom, spacing: 10) {
                    figure.fixedSize()
                    Spacer(minLength: 0)
                    VStack(alignment: .trailing, spacing: 3) {
                        status
                        reset
                    }.fixedSize()
                }
                VStack(alignment: .leading, spacing: 4) {
                    figure
                    status
                    reset
                }
            }
            PanelBar(percent: percent, brand: .codex)
        }
    }

    private func weeklyStrip(_ weekly: RateLimitWindow) -> some View {
        let language = settings.language
        return HStack(spacing: 7) {
            Text(RedesignL10n.text(.weeklyRemaining, language: language))
                .meterText(.detail, size: 11.5).foregroundStyle(Color.meterSecondary)
            Spacer(minLength: 0)
            Text(RedesignL10n.reset(weekly.resetsAt, language: language, includeTime: false))
                .meterText(.detail, size: 10).foregroundStyle(Color.meterSecondary)
                .multilineTextAlignment(.trailing)
                .help(RedesignL10n.reset(weekly.resetsAt, language: language))
            Text(panelPercent(weekly.remainingPercent))
                .meterText(.value, size: 14, weight: .bold, monospaced: true)
                .foregroundStyle(weekly.remainingPercent < 30 ? Color.meterDanger : Color.meterPrimary)
                .fixedSize()
        }
    }

    @ViewBuilder private var unavailable: some View {
        let language = settings.language
        if store.isRefreshing || store.state == .idle {
            HStack(spacing: 9) {
                ProgressView().controlSize(.small)
                Text(RedesignL10n.text(.readingAccount, language: language))
            }.meterText(.detail, size: 11).foregroundStyle(Color.meterSecondary).padding(.vertical, 10)
        } else {
            let detail = store.refreshErrorMessage ?? (store.snapshot?.account == nil
                ? RedesignL10n.text(.signInHint, language: language) : L10n.text(.noQuotaExplanation, language: language))
            HStack(spacing: 10) {
                Text(detail).meterText(.detail, size: 11).foregroundStyle(Color.meterSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Button(L10n.text(.retry, language: language)) { Task { await store.refresh() } }
                    .buttonStyle(.link)
                    .foregroundStyle(AgentKind.codex.accent)
                    .fixedSize()
            }.padding(.vertical, 4)
        }
    }
}

struct TokenActivityCard: View {
    @EnvironmentObject private var store: UsageStore
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Binding var quotaExpanded: Bool
    @Binding var modelsExpanded: Bool

    var body: some View {
        let language = settings.language
        let usage = store.hasLoadedLocalTodayUsage ? store.localTodayUsage : nil
        let rows = store.modelUsage(.day, containing: Date())
        let sizes = settings.fontSettings.sizes(for: .tokenActivity)
        let columns = sizes.detail >= 12 || sizes.value >= 20 ? 2 : 4

        PanelCard(glass: true) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 7) {
                    Text(L10n.text(.todayDetails, language: language)).meterText(.title, size: 13, weight: .semibold)
                    PanelBadge(text: "UTC").help(UsageDayL10n.help(containing: Date(), period: .day, language: language))
                    Spacer(minLength: 0)
                    if usage != nil {
                        HStack(spacing: 5) {
                            Circle().fill(Color.meterSuccess).frame(width: 6, height: 6)
                            Text(RedesignL10n.text(.localLive, language: language)).meterText(.detail, size: 10.5)
                        }.foregroundStyle(Color.meterSecondary)
                    }
                }
                PanelTokenNumber(value: usage?.totalTokens, size: 28, unitSize: 13, showsTokenUnit: true)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: columns), spacing: 6) {
                    metric(.input, usage?.inputTokens)
                    metric(.output, usage?.outputTokens)
                    metric(.cached, usage?.cachedInputTokens)
                    DailyQuotaMetric(usage: store.dailyQuota, expanded: $quotaExpanded)
                }
                if quotaExpanded { DailyQuotaDetails(usage: store.dailyQuota) }
                Divider()
                Button {
                    withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.18)) { modelsExpanded.toggle() }
                } label: {
                    HStack(spacing: 5) {
                        Text(AgentL10n.text(.todayModels, language)).meterText(.title, size: 11.5, weight: .semibold)
                        if !rows.isEmpty {
                            Text(rows.count.formatted()).meterText(.detail, size: 10).foregroundStyle(Color.meterSecondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.down").font(.system(size: 9, weight: .semibold))
                            .rotationEffect(.degrees(modelsExpanded ? 180 : 0))
                            .foregroundStyle(Color.meterSecondary)
                    }.contentShape(Rectangle())
                }.buttonStyle(PanelPressStyle()).accessibilityIdentifier("today-models-toggle")
                if modelsExpanded { ModelUsageRows(rows: rows, isLoaded: usage != nil) }
            }
        }.meterTypography(for: .tokenActivity)
    }

    private func metric(_ key: RedesignL10n.Key, _ value: Int64?) -> some View {
        PanelMetric(title: RedesignL10n.text(key, language: settings.language),
                    value: PanelTokenAmount(value, language: settings.language).text, size: 12, padding: 8)
    }
}

struct CodexActivityCard: View {
    @EnvironmentObject private var settings: AppSettings
    let snapshot: CodexUsageSnapshot?

    var body: some View {
        let language = settings.language
        PanelCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text(AgentL10n.text(.activity, language)).meterText(.title, size: 13, weight: .semibold)
                    Spacer(minLength: 0)
                    if let streak = snapshot?.usageSummary?.currentStreakDays {
                        PanelBadge(text: RedesignL10n.streak(streak, language: language), tone: .brand)
                    }
                }
                if settings.showActivityOverviewCard {
                    overview.meterTypography(for: .activityOverview)
                }
                if settings.showUsageHeatmapCard {
                    PanelHeatmap(values: snapshot?.dailyUsage ?? [],
                                 total: snapshot.flatMap { $0.dailyUsage.isEmpty ? nil : $0.tokensInLastDays(120) })
                        .meterTypography(for: .usageHeatmap)
                }
                if settings.showUsageSummaryCard { milestones.meterTypography(for: .usageSummary) }
            }
        }.meterTypography(for: .activityOverview)
            .accessibilityIdentifier("codex-activity-card")
    }

    private var overview: some View {
        let language = settings.language
        let now = Date()
        let yesterday = UsageCalendar.calendar.date(byAdding: .day, value: -1, to: now)
            .flatMap { snapshot?.tokenUsage(on: $0)?.tokens }
        let recent = AccountUsageBuilder.periods(from: snapshot?.dailyUsage ?? [], period: .day, count: 7, endingAt: now)
        let week = recent.contains { $0.tokens != nil } ? snapshot?.tokensInLastDays(7, endingAt: now) : nil
        let month = AccountUsageBuilder.periods(from: snapshot?.dailyUsage ?? [], period: .month, count: 1, endingAt: now).first?.tokens
        return HStack(spacing: 8) {
            PanelMetric(title: AgentL10n.text(.yesterday, language), value: token(yesterday))
            PanelMetric(title: L10n.text(.lastSevenDays, language: language), value: token(week))
            PanelMetric(title: RedesignL10n.text(.month, language: language), value: token(month))
        }
        .padding(.horizontal, 11).padding(.vertical, 9)
        .background(Color.meterControl, in: RoundedRectangle(cornerRadius: 10))
    }

    private var milestones: some View {
        let language = settings.language
        let summary = snapshot?.usageSummary
        let streak = summary?.longestStreakDays.map { "\($0) " + RedesignL10n.text(.days, language: language) } ?? "—"
        return VStack(spacing: 7) {
            HStack(spacing: 7) {
                milestone(L10n.text(.lifetimeTokens, language: language), token(summary?.lifetimeTokens))
                milestone(RedesignL10n.peakTitle(language), token(summary?.peakDailyTokens))
            }
            HStack(spacing: 7) {
                milestone(L10n.text(.longestStreak, language: language), streak)
                milestone(L10n.text(.longestTask, language: language), duration(summary?.longestRunningTurnSeconds))
            }
        }
    }

    private func milestone(_ title: String, _ value: String) -> some View {
        PanelMetric(title: title, value: value, size: 14, padding: 9)
    }

    private func token(_ value: Int64?) -> String {
        PanelTokenAmount(value, language: settings.language).text
    }

    private func duration(_ seconds: Int?) -> String {
        guard let seconds else { return "—" }
        let minutes = seconds > 0 ? max(1, seconds / 60) : 0
        let language = settings.language
        let hours = minutes >= 60 ? "\(minutes / 60) " + RedesignL10n.text(.hours, language: language) + " " : ""
        return hours + "\(minutes % 60) " + RedesignL10n.text(.minutes, language: language)
    }
}

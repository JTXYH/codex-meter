import SwiftUI

struct MonthlyUsageCard: View {
    @EnvironmentObject private var store: UsageStore
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.meterBrand) private var brand
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Binding var selectedDates: [UsagePeriod: Date]

    private var period: UsagePeriod { settings.usageStatisticsPeriod }
    private var range: Int { settings.usageStatisticsRange(for: period) }

    var body: some View {
        let records = store.statisticsUsage(period, count: range)
        let selected = records.first(where: { $0.start == selectedDates[period] }) ?? records.first
        let modelTaskID = "\(period.rawValue)-\(selected?.start.timeIntervalSince1970 ?? 0)-\(store.snapshot?.account?.usageIdentity ?? "")"
        PanelCard {
            VStack(alignment: .leading, spacing: 9) {
                heading
                periodControl
                if !records.isEmpty { dateTabs(records, selected: selected?.start) }
                PanelTokenNumber(value: store.hasLoadedRemoteSnapshot ? selected?.tokens : nil,
                                 size: 26, unitSize: 12, showsTokenUnit: true)
                    .contentTransition(.numericText())
                if let selected { models(selected) }
            }
        }
        .meterTypography(for: .monthlyUsage)
        .accessibilityIdentifier("history-card")
        .onChange(of: records.map(\.start)) { _, dates in
            if let date = selectedDates[period], !dates.contains(date) { selectedDates[period] = nil }
        }
        .task(id: modelTaskID) {
            guard let selected else { return }
            await store.loadAccountModels(for: period, containing: selected.start)
        }
    }

    private var heading: some View {
        let language = settings.language
        let selection = Binding(
            get: { range },
            set: { settings.setUsageStatisticsRange($0, for: period) }
        )
        return PanelAdaptiveHeading(title: AgentL10n.text(.history, language),
                                    badge: AgentL10n.text(.acrossDevices, language)) {
            HStack(spacing: 6) {
                Text("UTC").meterText(.detail, size: 10).foregroundStyle(Color.meterSecondary)
                    .help(UsageDayL10n.help(containing: Date(), period: period, language: language))
                Picker(L10n.text(.monthlyUsageRange, language: language), selection: selection) {
                    ForEach(period.ranges, id: \.self) { count in
                        Text(UsageStatisticsL10n.range(count, period: period, language: language)).tag(count)
                    }
                }
                .labelsHidden().pickerStyle(.menu).controlSize(.small)
                .accessibilityIdentifier("monthly-range-button")
            }
        }
    }

    private var periodControl: some View {
        Picker(UsageStatisticsL10n.text(.period, language: settings.language), selection: $settings.usageStatisticsPeriod) {
            ForEach(UsagePeriod.statisticsPeriods) { option in
                Text(SettingsCopy.period(option, language: settings.language))
                    .tag(option)
                    .accessibilityIdentifier("usage-period-\(option.rawValue)")
            }
        }
        .labelsHidden().meterTabPicker()
    }

    private func dateTabs(_ records: [AccountPeriodUsage], selected: Date?) -> some View {
        let language = settings.language
        return ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 5) {
                    ForEach(records) { record in
                        let active = record.start == selected
                        Button {
                            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.17)) { selectedDates[period] = record.start }
                        } label: {
                            Text(UsageStatisticsL10n.label(record.start, period: period, language: language, calendar: UsageCalendar.calendar))
                                .meterText(.detail, size: 10.5, weight: active ? .semibold : .regular)
                                .foregroundStyle(active ? brand.accent : Color.meterSecondary)
                                .padding(.horizontal, 9).padding(.vertical, 5)
                                .background(active ? brand.accentSoft : Color.meterControl, in: RoundedRectangle(cornerRadius: 8))
                                .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(active ? brand.ring : .clear) }
                                .fixedSize()
                        }.buttonStyle(PanelPressStyle()).id(record.start)
                            .accessibilityAddTraits(active ? .isSelected : [])
                            .help(UsageStatisticsL10n.dateCaption(record.start, period: period, language: language, calendar: UsageCalendar.calendar))
                    }
                }
            }
            .onChange(of: selected) { _, date in if let date { proxy.scrollTo(date) } }
            .onAppear { if let selected { proxy.scrollTo(selected) } }
        }
    }

    private func models(_ selected: AccountPeriodUsage) -> some View {
        let list = store.accountModels(for: period, containing: selected.start)
        let language = settings.language
        return VStack(alignment: .leading, spacing: 6.5) {
            if list.models.isEmpty || (list.isStale && list.state == .failed) {
                HStack {
                    if list.state == .loading { ProgressView().controlSize(.small) }
                    Text(modelStateText(list.state))
                        .meterText(.detail, size: 10.5).foregroundStyle(Color.meterSecondary)
                    if list.state == .failed {
                        Spacer(minLength: 4)
                        Button(L10n.text(.retry, language: language)) {
                            let requested = period
                            Task { await store.loadAccountModels(for: requested, containing: selected.start, force: true) }
                        }.buttonStyle(.link)
                    }
                }.frame(maxWidth: .infinity, alignment: .leading)
            }
            ForEach(list.models) { model in
                PanelModelRow(name: model.model, isFast: model.isFast, share: model.usageShare) {
                    Text(ModelUsageL10n.share(model.usageShare, language: language))
                        .help(ModelUsageL10n.text(model.usageShare == nil ? .shareUnavailable : .shareHint, language: language))
                        .accessibilityLabel(ModelUsageL10n.text(.share, language: language))
                        .accessibilityValue(ModelUsageL10n.share(model.usageShare, language: language))
                }
            }
        }.accessibilityIdentifier("historical-models")
    }

    private func modelStateText(_ state: AccountModelLoadState) -> String {
        let key: RedesignL10n.Key = switch state {
        case .idle, .loading: .modelsLoading
        case .unsupported: .modelsUnavailable
        case .failed: .modelsFailed
        case .loaded: .noModels
        }
        return RedesignL10n.text(key, language: settings.language)
    }
}

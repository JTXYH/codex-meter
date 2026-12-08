import SwiftUI

struct MonthlyUsageCard: View {
    @EnvironmentObject private var store: UsageStore
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.meterBrand) private var brand
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Binding var selectedDates: [UsagePeriod: Date]
    @State private var isRangePopoverPresented = false
    @State private var rangeTriggerSize = CGSize(width: 80, height: 23)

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
        .overlay(alignment: .topTrailing) {
            if isRangePopoverPresented {
                MonthlyRangePopover(selection: range, language: settings.language, period: period) { count in
                    settings.setUsageStatisticsRange(count, for: period)
                    isRangePopoverPresented = false
                }
                .background(MonthlyRangeDismissObserver(triggerSize: rangeTriggerSize) { isRangePopoverPresented = false }.allowsHitTesting(false))
                .padding(.top, 37).padding(.trailing, 15)
            }
        }
        .zIndex(isRangePopoverPresented ? 1 : 0)
        .meterTypography(for: .monthlyUsage)
        .accessibilityIdentifier("history-card")
        .onDisappear { isRangePopoverPresented = false }
        .onChange(of: period) { _, _ in isRangePopoverPresented = false }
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
        let label = UsageStatisticsL10n.range(range, period: period, language: language)
        return HStack(spacing: 6) {
            Text(AgentL10n.text(.history, language)).meterText(.title, size: 13, weight: .semibold)
            PanelBadge(text: AgentL10n.text(.acrossDevices, language))
            Spacer(minLength: 0)
            Text("UTC").meterText(.detail, size: 10).foregroundStyle(Color.meterSecondary)
                .help(UsageDayL10n.help(containing: Date(), period: period, language: language))
            Button { isRangePopoverPresented.toggle() } label: {
                HStack(spacing: 5) {
                    Text(label).lineLimit(1)
                    Image(systemName: "chevron.down").font(.system(size: 7))
                }.meterText(.detail, size: 10).foregroundStyle(Color.meterSecondary)
                    .padding(.horizontal, 7).padding(.vertical, 4)
                    .background(Color.meterControl, in: RoundedRectangle(cornerRadius: 6))
            }.buttonStyle(PanelPressStyle())
                .background {
                    GeometryReader { geometry in
                        Color.clear.onAppear { rangeTriggerSize = geometry.size }
                            .onChange(of: geometry.size) { _, size in rangeTriggerSize = size }
                    }
                }
                .accessibilityLabel(L10n.text(.monthlyUsageRange, language: language))
                .accessibilityValue(label)
                .accessibilityIdentifier("monthly-range-button")
        }
    }

    private var periodControl: some View {
        HStack(spacing: 3) {
            ForEach(UsagePeriod.statisticsPeriods) { option in
                let selected = period == option
                Button {
                    withAnimation(reduceMotion ? nil : .easeOut(duration: 0.17)) { settings.usageStatisticsPeriod = option }
                } label: {
                    Text(SettingsCopy.period(option, language: settings.language))
                        .meterText(.detail, size: 11, weight: selected ? .semibold : .medium)
                        .foregroundStyle(selected ? brand.accent : Color.meterSecondary)
                        .frame(maxWidth: .infinity).frame(minHeight: 27)
                        .background(selected ? Color.meterCard : .clear, in: RoundedRectangle(cornerRadius: 7.5))
                        .contentShape(Rectangle())
                }.buttonStyle(PanelPressStyle())
                    .accessibilityAddTraits(selected ? .isSelected : [])
                    .accessibilityIdentifier("usage-period-\(option.rawValue)")
            }
        }
        .padding(3).background(Color.meterControl, in: RoundedRectangle(cornerRadius: 10))
        .accessibilityElement(children: .contain)
        .accessibilityLabel(UsageStatisticsL10n.text(.period, language: settings.language))
    }

    private func dateTabs(_ records: [AccountPeriodUsage], selected: Date?) -> some View {
        let language = settings.language
        return ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 5) {
                    ForEach(records) { record in
                        let active = record.start == selected
                        Button {
                            isRangePopoverPresented = false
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
                        }.buttonStyle(SettingsButtonStyle(kind: .link))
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

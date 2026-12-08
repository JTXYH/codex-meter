import SwiftUI

enum DailyQuotaL10n {
    enum Key: Int { case title, detail, localTime, waiting, card, scheduled, recovery, awaitingCardBalance }

    static func text(_ key: Key, _ language: AppLanguage) -> String {
        let values: [String]
        switch language {
        case .simplifiedChinese:
            values = ["今日消耗", "消耗明细", "本地时间", "等待读取今天的额度。", "已使用重置卡", "周期重置", "重置", "已使用重置卡，等待额度更新。"]
        case .traditionalChinese:
            values = ["今日消耗", "消耗明細", "本地時間", "等候讀取今天的額度。", "已使用重設卡", "週期重設", "額度回升，原因待確認", "已使用重設卡，等候額度更新。"]
        case .english:
            values = ["Used today", "Quota usage", "Local time", "Waiting for today’s quota.", "Reset card used", "Scheduled reset", "Balance restored · cause unknown", "Reset card used. Waiting for the new balance."]
        case .japanese:
            values = ["今日の消費", "消費の内訳", "現地時間", "今日の残量を取得中です。", "リセットカードを使用", "定期リセット", "残量が回復・理由不明", "リセットカードを使用しました。残量の更新を待っています。"]
        case .korean:
            values = ["오늘 사용량", "사용 내역", "현지 시간", "오늘의 잔여 한도를 기다리는 중입니다.", "초기화 카드 사용", "정기 초기화", "잔량 회복 · 원인 미확인", "초기화 카드를 사용했습니다. 잔량이 갱신되기를 기다립니다."]
        case .spanish:
            values = ["Uso de hoy", "Consumo de cuota", "Hora local", "Esperando la cuota de hoy.", "Tarjeta utilizada", "Restablecimiento periódico", "Cuota recuperada · causa desconocida", "Tarjeta utilizada. A la espera del nuevo saldo."]
        }
        return values[key.rawValue]
    }

    static func percent(_ value: Double, _ language: AppLanguage, lowerBound: Bool = false) -> String {
        let format = FloatingPointFormatStyle<Double>.number.precision(.fractionLength(0...1)).locale(language.locale)
        return lowerBound ? "≥" + value.formatted(format.rounded(rule: .down)) + "%" : value.formatted(format) + "%"
    }
}

struct DailyQuotaMetric: View {
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let usage: DailyQuotaUsage?
    @Binding var expanded: Bool

    var body: some View {
        let title = DailyQuotaL10n.text(.title, settings.language)
        let hasCard = usage?.pendingCardAt != nil || usage?.segments.contains { $0.reset == .card } == true
        let value = quotaTotal(usage, settings.language)
        Button {
            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.18)) { expanded.toggle() }
        } label: {
            PanelMetric(title: title, value: value, size: 12, padding: 8, isAction: true, expanded: expanded)
        }
        .buttonStyle(PanelPressStyle())
        .help(DailyQuotaL10n.text(.detail, settings.language))
        .accessibilityLabel(title)
        .accessibilityValue(value + (hasCard ? " · " + DailyQuotaL10n.text(.card, settings.language) : ""))
        .accessibilityIdentifier("today-quota-consumption")
    }
}

func quotaTotal(_ usage: DailyQuotaUsage?, _ language: AppLanguage) -> String {
    guard let usage, let total = usage.total else { return "—" }
    return DailyQuotaL10n.percent(total, language, lowerBound: usage.isLowerBound)
}

struct DailyQuotaDetails: View {
    @EnvironmentObject private var settings: AppSettings
    let usage: DailyQuotaUsage?
    var title: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let title {
                Text(title).meterText(.title, size: 11, weight: .semibold)
            } else {
                HStack {
                    Text(AgentL10n.text(.midnight, settings.language)).meterText(.title, size: 11, weight: .semibold)
                    Spacer(minLength: 0)
                    Text(text(.localTime)).meterText(.detail, size: 10).foregroundStyle(Color.meterSecondary)
                }
            }

            if let usage, !usage.segments.isEmpty {
                ForEach(usage.segments) { segment in
                    if let reset = segment.reset {
                        PanelBadge(text: text(reset == .card ? .card : reset == .scheduled ? .scheduled : .recovery)
                                   + " · " + clock(segment.scheduledResetAt ?? segment.start), tone: .brand)
                    }
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(segment.start == segment.end ? clock(segment.start) : "\(clock(segment.start)) – \(clock(segment.end))")
                                .meterText(.title, size: 11)
                            Text("\(percent(segment.opening)) → \(percent(segment.remaining))")
                                .meterText(.detail, size: 10).foregroundStyle(Color.meterSecondary)
                        }
                        Spacer()
                        Text(usage.total == nil ? "—" : percent(segment.spent))
                            .meterText(.value, size: 12.5, weight: .bold, monospaced: true)
                    }
                }
                if usage.pendingCardAt != nil {
                    PanelBadge(text: text(.awaitingCardBalance), tone: .brand)
                }
            } else {
                Text(text(.waiting)).meterText(.detail, size: 11).foregroundStyle(Color.meterSecondary)
            }
        }
        .padding(.horizontal, 11).padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.meterControl, in: RoundedRectangle(cornerRadius: 11))
    }

    private func text(_ key: DailyQuotaL10n.Key) -> String { DailyQuotaL10n.text(key, settings.language) }
    private func percent(_ value: Double) -> String { DailyQuotaL10n.percent(value, settings.language) }
    private func clock(_ date: Date) -> String { RedesignL10n.clock(date, language: settings.language) }
}

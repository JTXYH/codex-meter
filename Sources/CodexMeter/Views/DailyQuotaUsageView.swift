import SwiftUI

enum DailyQuotaL10n {
    enum Key: Int { case title, detail, localTime, waiting, firstReading, partial, card, scheduled, recovery, awaitingCardBalance }

    static func text(_ key: Key, _ language: AppLanguage) -> String {
        let values: [String]
        switch language {
        case .simplifiedChinese:
            values = ["今日消耗", "消耗明细", "本地时间", "等待读取今天的额度。", "已记下起始额度，等待下一次刷新。", "缺少零点读数，从今天第一次读取额度时算起。", "已使用重置卡", "周期重置", "额度回升，原因待确认", "已使用重置卡，等待额度更新。"]
        case .traditionalChinese:
            values = ["今日消耗", "消耗明細", "本地時間", "等候讀取今天的額度。", "已記下起始額度，等候下次重新整理。", "缺少零點的紀錄，從今天第一次讀取額度時算起。", "已使用重設卡", "週期重設", "額度回升，原因待確認", "已使用重設卡，等候額度更新。"]
        case .english:
            values = ["Used today", "Quota usage", "Local time", "Waiting for today’s quota.", "Starting balance recorded. Waiting for the next reading.", "The midnight reading is missing. The total starts at the first reading.", "Reset card used", "Scheduled reset", "Balance restored · cause unknown", "Reset card used. Waiting for the new balance."]
        case .japanese:
            values = ["今日の消費", "消費の内訳", "現地時間", "今日の残量を取得中です。", "開始残量を記録しました。次の読み取りを待っています。", "午前0時の記録がないため、最初の記録から集計します。", "リセットカードを使用", "定期リセット", "残量が回復・理由不明", "リセットカードを使用しました。残量の更新を待っています。"]
        case .korean:
            values = ["오늘 사용량", "사용 내역", "현지 시간", "오늘의 잔여 한도를 기다리는 중입니다.", "시작 잔량을 기록했습니다. 다음 조회를 기다립니다.", "자정 기록이 없어 첫 조회부터 합산합니다.", "초기화 카드 사용", "정기 초기화", "잔량 회복 · 원인 미확인", "초기화 카드를 사용했습니다. 잔량이 갱신되기를 기다립니다."]
        case .spanish:
            values = ["Uso de hoy", "Consumo de cuota", "Hora local", "Esperando la cuota de hoy.", "Saldo inicial guardado. A la espera de la siguiente lectura.", "Falta la lectura de medianoche. El total empieza con la primera lectura.", "Tarjeta utilizada", "Restablecimiento periódico", "Cuota recuperada · causa desconocida", "Tarjeta utilizada. A la espera del nuevo saldo."]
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
    let usage: DailyQuotaUsage?
    @Binding var expanded: Bool

    var body: some View {
        let title = DailyQuotaL10n.text(.title, settings.language)
        let hasCard = usage?.pendingCardAt != nil || usage?.segments.contains { $0.reset == .card } == true
        let value = usage.flatMap { day in
            day.total.map { DailyQuotaL10n.percent($0, settings.language, lowerBound: day.isLowerBound) }
        } ?? "—"
        Button { expanded.toggle() } label: {
            TodayDetailMetric(title: title, value: value).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(DailyQuotaL10n.text(.detail, settings.language))
        .accessibilityLabel(title)
        .accessibilityValue(value + (hasCard ? " · " + DailyQuotaL10n.text(.card, settings.language) : ""))
        .accessibilityIdentifier("today-quota-consumption")
    }
}

struct DailyQuotaDetails: View {
    @EnvironmentObject private var settings: AppSettings
    let usage: DailyQuotaUsage?

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            PanelCardHeading(title: text(.detail), trailing: text(.localTime))
            if let usage {
                ForEach(usage.segments) { segment in
                    if let reset = segment.reset {
                        Label {
                            Text(text(reset == .card ? .card : reset == .scheduled ? .scheduled : .recovery))
                        } icon: {
                            Image(systemName: reset == .card ? "creditcard" : "arrow.clockwise")
                        }
                        .meterText(.detail, size: 11)
                        .foregroundStyle(Color.meterSecondary)
                    }
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(segment.start == segment.end ? clock(segment.start) : "\(clock(segment.start)) – \(clock(segment.end))")
                                .meterText(.title, size: 11)
                            Text("\(percent(segment.opening)) → \(percent(segment.remaining))")
                                .meterText(.detail, size: 10).foregroundStyle(Color.meterSecondary)
                        }
                        Spacer()
                        Text(usage.total == nil ? "—" : percent(segment.spent)).meterText(.value, size: 13, weight: .semibold)
                    }
                }
                if usage.pendingCardAt != nil {
                    Label(text(.awaitingCardBalance), systemImage: "creditcard")
                        .meterText(.detail, size: 11).foregroundStyle(Color.meterSecondary)
                }
                if usage.missedMidnight {
                    Text(text(usage.total == nil ? .firstReading : .partial))
                        .meterText(.detail, size: 10).foregroundStyle(Color.meterSecondary)
                }
            } else {
                Text(text(.waiting)).meterText(.detail, size: 11).foregroundStyle(Color.meterSecondary)
            }
            PanelRule()
        }.padding(.top, 12)
    }

    private func text(_ key: DailyQuotaL10n.Key) -> String { DailyQuotaL10n.text(key, settings.language) }
    private func percent(_ value: Double) -> String { DailyQuotaL10n.percent(value, settings.language) }
    private func clock(_ date: Date) -> String { RedesignL10n.clock(date, language: settings.language) }
}

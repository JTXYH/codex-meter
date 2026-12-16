import SwiftUI

struct PanelTokenAmount {
    let number: String
    let unit: String
    var text: String { number + unit }

    init(_ value: Int64?, language: AppLanguage) {
        guard let value else { number = "—"; unit = ""; return }
        let n = Double(value)
        let chinese = language == .simplifiedChinese || language == .traditionalChinese
        let eastAsian = chinese || language == .japanese || language == .korean
        let scale: Double
        if eastAsian {
            if abs(n) >= 100_000_000 {
                scale = 100_000_000
                unit = language == .simplifiedChinese ? "亿" : language == .korean ? "억" : "億"
            } else if abs(n) >= 10_000 {
                scale = 10_000
                unit = (language == .simplifiedChinese || language == .japanese) ? "万" : language == .korean ? "만" : "萬"
            } else { scale = 1; unit = "" }
        } else {
            switch abs(n) {
            case 1_000_000_000...: scale = 1_000_000_000; unit = "B"
            case 1_000_000...: scale = 1_000_000; unit = "M"
            case 1_000...: scale = 1_000; unit = "K"
            default: scale = 1; unit = ""
            }
        }
        let scaled = n / scale
        let digits = scale == 1 || abs(scaled) >= 1000 || (eastAsian && scale == 10_000 && abs(scaled) >= 100) ? 0 : abs(scaled) >= 10 ? 1 : 2
        number = scaled.formatted(.number.grouping(.never).precision(.fractionLength(0...digits)).locale(language.locale))
    }
}

struct PanelTokenNumber: View {
    @EnvironmentObject private var settings: AppSettings
    let value: Int64?
    var size: CGFloat
    var unitSize: CGFloat? = nil
    var spacing: CGFloat = 2
    var showsTokenUnit = false

    var body: some View {
        let amount = PanelTokenAmount(value, language: settings.language)
        HStack(alignment: .firstTextBaseline, spacing: spacing) {
            Text(amount.number).meterText(.value, size: size, weight: .bold)
                .tracking(size >= 25 ? -1 : -0.6)
            if !amount.unit.isEmpty || (showsTokenUnit && value != nil) {
                let unit = [amount.unit, showsTokenUnit ? "Token" : ""].filter { !$0.isEmpty }.joined(separator: " ")
                Text(unit).meterText(.detail, size: unitSize ?? size, weight: .semibold)
                    .foregroundStyle(Color.meterSecondary)
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(value.map { String($0) + " Token" } ?? "—")
    }
}

struct PanelCardHeading: View {
    let title: String
    var trailing: String? = nil
    var body: some View {
        HStack(spacing: 10) {
            Text(title).meterText(.title, size: 13, weight: .semibold).tracking(0.1)
            Spacer(minLength: 0)
            if let trailing {
                Text(trailing).meterText(.detail, size: 10).foregroundStyle(Color.meterSecondary)
                    .lineLimit(1).minimumScaleFactor(0.7)
            }
        }.frame(minHeight: 19.5)
    }
}

struct PanelAdaptiveHeading<Trailing: View>: View {
    let title: String
    let badge: String
    @ViewBuilder var trailing: Trailing

    var body: some View {
        let heading = Text(title).meterText(.title, size: 13, weight: .semibold)
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 7) {
                heading.fixedSize()
                PanelBadge(text: badge).fixedSize()
                Spacer(minLength: 0)
                trailing.fixedSize()
            }
            VStack(alignment: .leading, spacing: 6) {
                heading
                HStack(spacing: 7) {
                    PanelBadge(text: badge)
                    Spacer(minLength: 0)
                    trailing.fixedSize()
                }
            }
        }
    }
}

struct PanelMetric: View {
    let title: String
    let value: String
    var size: CGFloat = 13
    var padding: CGFloat = 0
    var accented = false
    var isAction = false
    var expanded = false
    @Environment(\.meterBrand) private var brand

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 3) {
                Text(title).meterText(.detail, size: 10)
                    .lineLimit(1).minimumScaleFactor(0.72)
                if isAction {
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 7, weight: .semibold))
                        .rotationEffect(.degrees(expanded ? 180 : 0))
                        .accessibilityHidden(true)
                }
            }.foregroundStyle(Color.meterSecondary)
            Text(value).meterText(.value, size: size, weight: .bold, monospaced: true)
                .foregroundStyle(accented ? brand.accent : Color.meterPrimary)
                .lineLimit(1).minimumScaleFactor(0.68)
                .contentTransition(.numericText())
        }
        .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
        .padding(padding)
        .background(padding > 0 ? fill : .clear, in: RoundedRectangle(cornerRadius: 10))
        .overlay {
            if isAction {
                RoundedRectangle(cornerRadius: 10).strokeBorder(expanded ? brand.ring : Color.meterBorder)
            }
        }
        .contentShape(RoundedRectangle(cornerRadius: 10))
        .accessibilityElement(children: .combine)
    }

    private var fill: Color {
        if isAction { return expanded ? brand.accent.opacity(0.10) : .clear }
        return .meterControl
    }
}

struct PanelModelRow<Value: View>: View {
    @Environment(\.meterBrand) private var brand
    let name: String
    var detail: String?
    var isFast = false
    var share: Double?
    @ViewBuilder var value: Value

    var body: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 5) {
                    Text(name).meterText(.title, size: 11, weight: .semibold).lineLimit(1)
                        .help(name)
                    if isFast { PanelBadge(text: "Fast", tone: .brand).fixedSize() }
                }
                if let detail {
                    Text(detail).meterText(.detail, size: 9.5)
                        .foregroundStyle(Color.meterSecondary).lineLimit(1).minimumScaleFactor(0.72)
                }
            }
            Spacer(minLength: 0)
            value.meterText(.value, size: 11.5, weight: .semibold, monospaced: true)
                .lineLimit(1).fixedSize()
        }
        .padding(.horizontal, 10).padding(.vertical, 7)
        .background {
            GeometryReader { geometry in
                Color.meterControl
                    .overlay(alignment: .leading) {
                        brand.accentSoft.frame(width: geometry.size.width * min(max(share ?? 0, 0), 1))
                    }
            }
            .clipShape(RoundedRectangle(cornerRadius: 9))
        }
    }
}

func panelPercent(_ percent: Double?) -> String {
    guard let percent, percent.isFinite else { return "—" }
    return "\(Int(min(max(percent, 0), 100).rounded()))%"
}

import SwiftUI

struct PanelHeatmap: View {
    @Environment(\.meterBrand) private var brand
    @EnvironmentObject private var settings: AppSettings
    @State private var hoveredDate: Date?
    let values: [DailyTokenUsage]
    var date = Date()
    var calendar: Calendar = UsageCalendar.calendar
    var showsSteps = false
    var total: Int64?

    private static let dayCount = 120
    private static let columns = Array(repeating: GridItem(.flexible(minimum: 0), spacing: 3.5), count: 15)

    var body: some View {
        let days = HeatmapBuilder.columns(from: values, endingAt: date, dayCount: Self.dayCount, calendar: calendar)
            .flatMap { $0.compactMap { $0 } }
        let recorded = Set(values.map { calendar.startOfDay(for: $0.date) })
        VStack(alignment: .leading, spacing: 8) {
            LazyVGrid(columns: Self.columns, spacing: 3.5) {
                ForEach(days) { day in
                    let missing = !showsSteps && !recorded.contains(day.date)
                    cell(level: day.level, missing: missing)
                        .aspectRatio(1, contentMode: .fit)
                        .contentShape(Rectangle())
                        .onHover { inside in
                            if inside { hoveredDate = day.date }
                            else if hoveredDate == day.date { hoveredDate = nil }
                        }
                        .help(readout(day, missing: missing))
                        .accessibilityLabel(readout(day, missing: missing))
                }
            }
            HStack(spacing: 6) {
                if let hovered = days.first(where: { $0.date == hoveredDate }) {
                    Text(readout(hovered, missing: !showsSteps && !recorded.contains(hovered.date)))
                } else {
                    Text(AgentL10n.text(showsSteps ? .hoverSteps : .hoverTokens, settings.language))
                }
                Spacer(minLength: 0)
                Text(AgentL10n.text(.days120, settings.language))
                    .help(RedesignL10n.text(.heatmapTitle, language: settings.language))
                if let total {
                    Text(PanelTokenAmount(total, language: settings.language).text)
                        .fontWeight(.semibold).foregroundStyle(Color.meterPrimary)
                }
            }
            .meterText(.detail, size: 10)
            .foregroundStyle(Color.meterSecondary)
            .lineLimit(1).minimumScaleFactor(0.78)
        }.accessibilityIdentifier("activity-heatmap")
    }

    private func cell(level: HeatmapLevel, missing: Bool) -> some View {
        let shape = RoundedRectangle(cornerRadius: 3)
        let fill: Color = switch level {
        case .none: .meterTrack
        case .low: brand.accent.opacity(0.18)
        case .medium: brand.accent.opacity(0.38)
        case .high: brand.accent.opacity(0.68)
        case .peak: brand.accent
        }
        return shape.fill(fill)
            .overlay {
                if missing {
                    Canvas { context, size in
                        var lines = Path()
                        for x in stride(from: -size.height, to: size.width, by: 4) {
                            lines.move(to: CGPoint(x: x, y: size.height))
                            lines.addLine(to: CGPoint(x: x + size.height, y: 0))
                        }
                        context.stroke(lines, with: .color(.meterTertiary.opacity(0.28)), lineWidth: 1)
                    }
                    .clipShape(shape)
                }
            }
    }

    private func readout(_ day: HeatmapDay, missing: Bool) -> String {
        let language = settings.language
        let date = day.date.formatted(Date.FormatStyle(locale: language.locale, calendar: calendar, timeZone: calendar.timeZone).month().day())
        let count = day.tokens.formatted(.number.locale(language.locale))
        let value = missing ? AgentL10n.text(.missingDay, language)
            : count + " " + (showsSteps ? AgentL10n.text(.steps, language) : "Token")
        return date + " · " + value
    }
}

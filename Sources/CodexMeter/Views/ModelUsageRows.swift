import SwiftUI

struct ModelUsageRows: View {
    @EnvironmentObject private var settings: AppSettings
    let rows: [ModelTokenUsage]
    let isLoaded: Bool

    var body: some View {
        let language = settings.language
        let total = rows.reduce(0.0) { $0 + Double($1.usage.totalTokens) }
        VStack(alignment: .leading, spacing: 6) {
            if !isLoaded || rows.isEmpty {
                Text(isLoaded ? ModelUsageL10n.text(.noRecords, language: language)
                     : L10n.text(.calculatingUsage, language: language))
                    .meterText(.detail, size: 11).foregroundStyle(Color.meterSecondary)
                    .frame(maxWidth: .infinity, minHeight: 28, alignment: .leading)
            } else {
                ForEach(rows) { row in
                    let usage = row.usage
                    let input = RedesignL10n.text(.input, language: language) + " " + PanelTokenAmount(usage.inputTokens, language: language).text
                    let output = RedesignL10n.text(.output, language: language) + " " + PanelTokenAmount(usage.outputTokens, language: language).text
                    PanelModelRow(
                        name: row.displayModel.isEmpty ? ModelUsageL10n.text(.unknownModel, language: language) : row.displayModel,
                        detail: input + " · " + output,
                        isFast: row.isFast, share: total > 0 ? Double(usage.totalTokens) / total : nil
                    ) {
                        Text(PanelTokenAmount(usage.totalTokens, language: language).text)
                    }
                }
            }
        }.accessibilityIdentifier("model-usage-rows")
    }
}

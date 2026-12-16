import SwiftUI

struct PanelDisclosureState {
    var emailRevealed = false
    var codexQuota = false
    var codexModels = true
    var antigravityPools: Set<AntigravityPool> = []
    var historyDates: [UsagePeriod: Date] = [:]
}

struct PanelContentView: View {
    @EnvironmentObject private var store: UsageStore
    @EnvironmentObject private var settings: AppSettings
    let agent: AgentKind
    @Binding var disclosure: PanelDisclosureState

    var body: some View {
#if compiler(>=6.2)
        if #available(macOS 26, *), agent == .codex {
            // Share the render pass without joining the two cards as they resize.
            GlassEffectContainer(spacing: 0) { cardStack }
        } else {
            cardStack
        }
#else
        cardStack
#endif
    }

    private var cardStack: some View {
        let cards = settings.panelOrder(for: agent).filter(settings.isPanelCardVisible)
        return VStack(spacing: 11) {
            if agent == .codex, !cards.contains(.codexQuota), let account = store.snapshot?.account {
                CodexAccountLine(account: account, emailRevealed: $disclosure.emailRevealed)
                    .padding(.horizontal, 15)
                    .meterTypography(for: .quota)
            }
            if cards.isEmpty {
                PanelCard {
                    VStack(alignment: .leading, spacing: 8) {
                        PanelCardHeading(title: RedesignL10n.text(.selectModules, language: settings.language))
                        Button(RedesignL10n.text(.configureLayout, language: settings.language)) {
                            SettingsWindowController.shared.show(section: .display)
                        }.buttonStyle(.link)
                    }
                }
            }
            ForEach(cards) { card in
                content(card).accessibilityIdentifier("panel-card-\(card.rawValue)")
            }
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder private func content(_ card: AgentPanelCard) -> some View {
        switch card {
        case .codexQuota: CodexQuotaCard(emailRevealed: $disclosure.emailRevealed)
        case .codexToday: TokenActivityCard(quotaExpanded: $disclosure.codexQuota, modelsExpanded: $disclosure.codexModels)
        case .codexAssets: CodexAssetsCard(snapshot: store.snapshot)
        case .codexHistory: MonthlyUsageCard(selectedDates: $disclosure.historyDates)
        case .codexActivity: CodexActivityCard(snapshot: store.snapshot)
        case .antigravityQuota: AntigravityQuotaCard()
        case .antigravitySpent: AntigravitySpentCard(expandedPools: $disclosure.antigravityPools)
        case .antigravityActivity: AntigravityActivityCard()
        case .antigravitySessions: AntigravitySessionsCard()
        }
    }
}

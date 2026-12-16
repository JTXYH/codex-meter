import SwiftUI

struct AgentDock: View {
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var selection

    var body: some View {
        let active = settings.activeAgent
        let agents = settings.enabledAgents
        HStack(spacing: 10) {
            ForEach(agents) { agent in
                AgentDockTile(agent: agent, selected: agent == active, canSwitch: agents.count > 1)
                    .matchedGeometryEffect(id: agent, in: selection)
            }
        }
        .background {
            if agents.count > 1 {
                Capsule()
                    .fill(active.selectionTint)
                    .padding(.vertical, 2)
                    .matchedGeometryEffect(id: active, in: selection, isSource: false)
                    .allowsHitTesting(false)
            }
        }
        .animation(reduceMotion ? nil : .smooth(duration: 0.22), value: active)
    }
}

private extension AgentKind {
    var selectionTint: Color {
        switch self {
        case .codex: adaptiveMeterColor(light: 0xd4f3e8, dark: 0x34d399, darkAlpha: 0.18)
        case .antigravity: adaptiveMeterColor(light: 0xddeaff, dark: 0x7c9aff, darkAlpha: 0.22)
        }
    }
}

private struct AgentDockTile: View {
    @EnvironmentObject private var codex: UsageStore
    @EnvironmentObject private var antigravity: AntigravityStore
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiate
    @Environment(\.colorSchemeContrast) private var contrast
    @State private var hovered = false
    let agent: AgentKind
    let selected: Bool
    let canSwitch: Bool

    var body: some View {
        let summary = detail
        Group {
            if canSwitch {
                Button { settings.selectAgent(agent) } label: {
                    title
                        .padding(.horizontal, 10)
                        .frame(minHeight: 28)
                        .background {
                            if hovered && !selected {
                                Capsule().fill(Color.meterControl).padding(.vertical, 2)
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(PanelPressStyle(radius: 14))
                .onHover { hovered = $0 }
                .accessibilityAddTraits(selected ? .isSelected : [])
            } else {
                title.accessibilityElement(children: .ignore)
            }
        }
        .help(summary)
        .accessibilityLabel(agent.title)
        .accessibilityValue(summary)
        .accessibilityIdentifier("agent-\(agent.rawValue)")
    }

    private var title: some View {
        HStack(spacing: 5) {
            if canSwitch && selected && (differentiate || contrast == .increased) {
                Image(systemName: "checkmark")
                    .font(.system(size: 12, weight: .bold))
                    .frame(width: 16, height: 16).accessibilityHidden(true)
            } else {
                AgentGlyph(agent: agent, size: 16).foregroundStyle(agent.accent)
            }
            Text(agent.title)
                .font(.system(size: 13, weight: .semibold))
                .lineLimit(1).minimumScaleFactor(0.88)
        }
        .foregroundStyle(selected ? agent.accent : Color.meterPrimary)
    }

    private var detail: String {
        let language = settings.language
        let pending = AgentL10n.text(.updating, language)
        let empty = AgentL10n.text(.noReading, language)
        switch agent {
        case .codex:
            guard let snapshot = codex.snapshot, let primary = snapshot.quotaCardPrimaryWindow else {
                return codex.isRefreshing ? pending : empty
            }
            return [primary, snapshot.quotaCardSecondaryWindow].compactMap { $0 }.map {
                MeterFormatters.quotaTitle(for: $0, language: language) + " " + panelPercent($0.remainingPercent)
            }.joined(separator: "\n")
        case .antigravity:
            guard let quota = antigravity.quota else { return antigravity.isRefreshing ? pending : empty }
            return AntigravityPool.allCases.map { pool in
                guard let lowest = quota.lowestWindow(in: pool) else { return pool.title + " · " + panelPercent(nil) }
                return pool.title + " · " + AgentL10n.window(lowest.window, language) + " " + panelPercent(lowest.bucket.remainingPercent)
            }.joined(separator: "\n")
        }
    }
}

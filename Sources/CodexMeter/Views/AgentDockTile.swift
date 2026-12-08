import SwiftUI

struct AgentDockTile: View {
    @EnvironmentObject private var codex: UsageStore
    @EnvironmentObject private var antigravity: AntigravityStore
    @EnvironmentObject private var settings: AppSettings
    @State private var hovered = false
    let agent: AgentKind
    let selected: Bool

    private var percent: Double? {
        agent == .codex ? codex.menuBarRemainingPercent : antigravity.quota?.preferredRemaining
    }

    var body: some View {
        Button { settings.selectAgent(agent) } label: {
            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 6) {
                    AgentGlyph(agent: agent)
                        .foregroundStyle(selected ? Color.white : agent.accent)
                        .frame(width: 20, height: 20)
                        .background(selected ? agent.accent : agent.accentSoft, in: RoundedRectangle(cornerRadius: 6))
                    Text(agent.title).font(.system(size: 11.5, weight: .semibold)).tracking(-0.17)
                        .foregroundStyle(selected ? Color.meterPrimary : Color.meterSecondary)
                        .lineLimit(1).minimumScaleFactor(0.72)
                    Spacer(minLength: 0)
                    Text(primaryValue).font(.system(size: 14, weight: .bold, design: .monospaced))
                        .tracking(-0.4)
                        .foregroundStyle((percent ?? 100) < 30 ? Color.meterDanger : Color.meterPrimary)
                        .fixedSize()
                }
                bars
                HStack(spacing: 5) {
                    Text(subtitle).font(.system(size: 9.5, weight: .medium)).foregroundStyle(Color.meterSecondary)
                        .lineLimit(1).minimumScaleFactor(0.73)
                    Spacer(minLength: 0)
                    if let tag {
                        Text(tag).font(.system(size: 9, weight: .semibold)).foregroundStyle(Color.meterSecondary)
                            .padding(.horizontal, 5).padding(.vertical, 1)
                            .background(Color.meterControl, in: RoundedRectangle(cornerRadius: 4))
                            .lineLimit(1)
                    }
                }.frame(minHeight: 12)
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 11).padding(.vertical, 9)
            .background(selected || hovered ? Color.meterCard : Color.meterCard.opacity(0.62),
                        in: RoundedRectangle(cornerRadius: 13))
            .overlay {
                RoundedRectangle(cornerRadius: 13)
                    .strokeBorder(selected ? agent.accent : hovered ? Color.meterBorderStrong : .meterBorder, lineWidth: 1.3)
            }
            .background {
                if selected {
                    RoundedRectangle(cornerRadius: 13).strokeBorder(agent.accentSoft, lineWidth: 3).padding(-2)
                        .shadow(color: agent.ring, radius: 7, y: 3)
                    RoundedRectangle(cornerRadius: 13).fill(Color.meterCard)
                        .shadow(color: agent.ring.opacity(0.52), radius: 7, y: 4)
                }
            }
            .overlay(alignment: .bottom) {
                if selected {
                    DockPointer().fill(Color.meterCard)
                        .overlay { DockPointer().stroke(agent.accent, style: StrokeStyle(lineWidth: 1.3, lineJoin: .round)) }
                        .frame(width: 12, height: 6).offset(y: 5)
                        .allowsHitTesting(false)
                }
            }
            .offset(y: selected ? -1 : 0)
            .contentShape(RoundedRectangle(cornerRadius: 13))
        }
        .buttonStyle(PanelPressStyle())
        .onHover { hovered = $0 }
        .help(detail)
        .accessibilityLabel(agent.title)
        .accessibilityValue(primaryValue + " · " + detail)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier("agent-\(agent.rawValue)")
    }

    @ViewBuilder private var bars: some View {
        if agent == .codex {
            PanelBar(percent: percent, brand: .codex, height: 4, gradient: false)
        } else {
            HStack(spacing: 4) {
                PanelBar(percent: gemini, brand: .antigravity, height: 4, gradient: false)
                PanelBar(percent: thirdParty, brand: .antigravity, height: 4, gradient: false)
            }
        }
    }

    private var primaryValue: String {
        if percent == nil, agent == .antigravity, antigravity.isRefreshing { return "…" }
        return panelPercent(percent)
    }

    private var gemini: Double? {
        antigravity.quota?.lowestWindow(in: .gemini)?.bucket.remainingPercent
    }

    private var thirdParty: Double? {
        antigravity.quota?.lowestWindow(in: .thirdParty)?.bucket.remainingPercent
    }

    private var subtitle: String {
        let language = settings.language
        if agent == .codex {
            return AgentL10n.text(.weekly, language) + " " + panelPercent(codex.snapshot?.weeklyWindow?.remainingPercent)
        }
        if antigravity.quota == nil, antigravity.isRefreshing { return AgentL10n.text(.updating, language) }
        return "G " + panelPercent(gemini) + " · 3P " + panelPercent(thirdParty)
    }

    private var detail: String {
        guard agent == .antigravity, let quota = antigravity.quota else { return subtitle }
        let language = settings.language
        return AntigravityPool.allCases.map { pool in
            guard let lowest = quota.lowestWindow(in: pool) else { return pool.title + " · " + panelPercent(nil) }
            return pool.title + " · " + AgentL10n.window(lowest.window, language) + " " + panelPercent(lowest.bucket.remainingPercent)
        }.joined(separator: "\n")
    }

    private var tag: String? {
        if agent == .codex { return codex.snapshot?.account?.displayPlan.uppercased() }
        return antigravity.quota == nil ? "CLI" : AgentL10n.text(.twoPools, settings.language)
    }
}

private struct DockPointer: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.minX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        }
    }
}

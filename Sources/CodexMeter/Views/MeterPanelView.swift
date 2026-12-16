import SwiftUI

struct MeterPanelView: View {
    @EnvironmentObject private var store: UsageStore
    @EnvironmentObject private var antigravity: AntigravityStore
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ObservedObject var presentation = PanelPresentationState()
    var size = MenuBarPanelPosition.size
    @State private var clockOpen = false
    @State private var disclosure = PanelDisclosureState()

    private var active: AgentKind { settings.activeAgent }
    private var language: AppLanguage { settings.language }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        VStack(spacing: 0) {
            header.fixedSize(horizontal: false, vertical: true)
            ZStack {
                ScrollView(.vertical) {
                    PanelContentView(agent: active, disclosure: $disclosure)
                        .padding(.horizontal, 12).padding(.top, 3).padding(.bottom, 8)
                        .frame(maxWidth: .infinity)
                }
                .scrollIndicators(.never, axes: .vertical)
                .id(active)
                .defaultScrollAnchor(.top)
                .transition(.opacity)
                .accessibilityIdentifier("panel-scroll")
            }
            .frame(maxHeight: .infinity)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.18), value: active)
            footer
                .overlay(alignment: .top) { Divider() }
        }
        .frame(width: size.width, height: size.height)
        .background { PanelBackground() }
        .clipShape(shape)
        .overlay { shape.strokeBorder(Color.meterBorder, lineWidth: 0.5).allowsHitTesting(false) }
        .foregroundStyle(Color.meterPrimary)
        .tint(active.accent)
        .environment(\.meterBrand, active)
        .meterTypography()
        .scaleEffect(reduceMotion || presentation.isPresented ? 1 : 0.985,
                     anchor: UnitPoint(x: presentation.anchorX, y: 0))
        .animation(reduceMotion ? nil : .easeOut(duration: 0.20), value: presentation.isPresented)
        .onChange(of: active) { _, _ in resetTransientState() }
        .onChange(of: presentation.isPresented) { _, visible in if !visible { resetTransientState() } }
        .onChange(of: settings.showPacificClockCard) { _, visible in if !visible { clockOpen = false } }
        .onChange(of: store.snapshot?.account) { _, _ in disclosure.emailRevealed = false }
        .onChange(of: settings.showQuotaCard) { _, _ in disclosure.emailRevealed = false }
        .onDisappear(perform: resetTransientState)
        .task(id: disclosure.emailRevealed) {
            guard disclosure.emailRevealed else { return }
            do {
                try await Task.sleep(for: .seconds(15), tolerance: .milliseconds(10))
                disclosure.emailRevealed = false
            } catch { return }
        }
    }

    private var header: some View {
        HStack(spacing: 0) {
            CodexIconView(size: 36)
            AgentDock().padding(.leading, settings.antigravityEnabled ? 16 : 9)
            Spacer(minLength: 4)
            headerActions
        }
        .padding(.horizontal, 14).padding(.top, 14).padding(.bottom, 6)
    }

    private var headerActions: some View {
        HStack(spacing: 2) {
            if settings.showPacificClockCard {
                PacificClockButton(isOpen: clockOpen) { clockOpen.toggle() }
                    .popover(isPresented: $clockOpen, arrowEdge: .bottom) {
                        PacificClockPopover()
                    }
            }
            let refreshing = store.isRefreshing || (settings.antigravityEnabled && antigravity.isRefreshing)
            Button {
                Task { await refreshAgents([store, antigravity], enabled: settings.enabledAgents) }
            } label: {
                Group {
                    if refreshing {
                        ProgressView().controlSize(.mini).tint(Color.meterSecondary)
                    } else {
                        PanelToolbarIcon(kind: .refresh)
                    }
                }.frame(width: 16, height: 16)
            }
            .buttonStyle(PanelToolbarButtonStyle())
            .disabled(store.isRefreshing && (!settings.antigravityEnabled || antigravity.isRefreshing))
            .help(AgentL10n.text(.refreshAll, language))
            .accessibilityLabel(AgentL10n.text(.refreshAll, language))
            .accessibilityIdentifier("panel-refresh")
        }
    }

    private var footer: some View {
        HStack {
            toolbarButton(.settings, title: L10n.text(.settings, language: language), id: "panel-settings", action: AppActions.openSettings)
            Spacer(minLength: 7)
            TimelineView(.periodic(from: Date(), by: 20)) { context in
                syncText(at: context.date)
            }
            Spacer(minLength: 7)
            toolbarButton(.power, title: L10n.text(.quit, language: language), id: "panel-quit", action: AppActions.quit)
        }
        .padding(.horizontal, 14).padding(.vertical, 7)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func syncText(at now: Date) -> some View {
        let provider: any AgentProvider = active == .codex ? store : antigravity
        let updated = provider.lastSuccessfulRefresh
        let error = active == .codex ? store.refreshErrorMessage
            : antigravity.quotaError.map { AgentL10n.quotaError($0, language) }
        let value: String
        if provider.isRefreshing {
            value = RedesignL10n.text(.refreshing, language: language)
        } else if error != nil {
            value = updated == nil ? RedesignL10n.text(.updateFailed, language: language)
                : RedesignL10n.text(.stale, language: language)
        } else if active == .codex, let failed = store.snapshot?.failedReads, !failed.isEmpty {
            let key: AgentL10n.Key = failed.count > 1 ? .quotaOnly
                : (failed.contains(.account) ? .accountNotUpdated : .historyNotUpdated)
            value = AgentL10n.text(key, language)
        } else if let updated {
            if now.timeIntervalSince(updated) < 60 {
                value = RedesignL10n.text(.justUpdated, language: language)
            } else {
                let clock = Calendar.current.isDate(updated, inSameDayAs: now)
                    ? RedesignL10n.clock(updated, language: language)
                    : updated.formatted(.dateTime.month(.abbreviated).day().hour().minute().locale(language.locale))
                value = AgentL10n.text(.lastUpdated, language) + " " + clock
            }
        } else {
            value = AgentL10n.text(.noReading, language)
        }
        return Text(value)
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(error == nil ? Color.meterSecondary : Color.meterDanger)
            .lineLimit(1).minimumScaleFactor(0.78)
            .help(error ?? value)
            .accessibilityIdentifier("panel-sync-status")
    }

    private func toolbarButton(_ kind: PanelToolbarIcon.Kind, title: String, id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            PanelToolbarIcon(kind: kind)
        }
        .buttonStyle(PanelToolbarButtonStyle())
        .help(title).accessibilityLabel(title).accessibilityIdentifier(id)
    }

    private func resetTransientState() {
        disclosure.emailRevealed = false
        clockOpen = false
    }
}

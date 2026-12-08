import SwiftUI

struct MeterPanelView: View {
    @EnvironmentObject private var store: UsageStore
    @EnvironmentObject private var antigravity: AntigravityStore
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ObservedObject var presentation = PanelPresentationState()
    var size = MenuBarPanelPosition.size
    @State private var isEmailRevealed = false
    @State private var clockOpen = false
    @State private var disclosure = PanelDisclosureState()

    private var active: AgentKind { settings.activeAgent }
    private var language: AppLanguage { settings.language }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 18)
        VStack(spacing: 0) {
            chrome.fixedSize(horizontal: false, vertical: true)
            ZStack {
                ScrollView(.vertical) {
                    PanelContentView(agent: active, disclosure: $disclosure)
                        .padding(.horizontal, 13).padding(.top, 13).padding(.bottom, 18)
                        .frame(maxWidth: .infinity)
                }
                .id(active)
                .defaultScrollAnchor(.top)
                .transition(.asymmetric(insertion: .opacity.combined(with: .offset(y: 4)), removal: .identity))
                .accessibilityIdentifier("panel-scroll")
            }
            .frame(maxHeight: .infinity)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.18), value: active)
            footer.fixedSize(horizontal: false, vertical: true)
        }
        .frame(width: size.width, height: size.height)
        .background(Color.meterPanel)
        .overlay(alignment: .topTrailing) {
            if clockOpen && settings.showPacificClockCard {
                PacificClockPopover()
                    .padding(.top, 42).padding(.trailing, 13)
                    .transition(.opacity.combined(with: .offset(y: -3)))
            }
        }
        .clipShape(shape)
        .overlay { shape.strokeBorder(Color.meterBorder).allowsHitTesting(false) }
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
        .onChange(of: store.snapshot?.account?.email) { _, _ in isEmailRevealed = false }
        .onDisappear(perform: resetTransientState)
        .task(id: isEmailRevealed) {
            guard isEmailRevealed else { return }
            do { try await Task.sleep(for: .seconds(15)); isEmailRevealed = false }
            catch { return }
        }
    }

    private var chrome: some View {
        VStack(spacing: 0) {
            header.frame(minHeight: 34).padding(.horizontal, 14).padding(.top, 10).padding(.bottom, 7)
            HStack(spacing: 8) {
                ForEach(settings.enabledAgents) { agent in
                    AgentDockTile(agent: agent, selected: agent == active)
                }
            }.padding(.horizontal, 12).padding(.top, 2).padding(.bottom, 13)
            PanelRule()
        }
        .background {
            RadialGradient(colors: [active.wash, .clear], center: .top, startRadius: 0, endRadius: 255)
        }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.22), value: active)
    }

    private var header: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 7) {
                    Text(L10n.appName).font(.system(size: 13, weight: .bold)).tracking(-0.24)
                    HStack(spacing: 4.5) {
                        AgentGlyph(agent: active, size: 10)
                        Text(active.title).font(.system(size: 10.5, weight: .semibold))
                    }
                    .foregroundStyle(active.accent)
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(active.accentSoft, in: Capsule())
                }
                if active == .codex, let email = store.snapshot?.account?.email, !email.isEmpty {
                    emailButton(email)
                }
            }
            Spacer(minLength: 0)
            if settings.showPacificClockCard {
                PacificClockPill(isOpen: clockOpen) {
                    withAnimation(reduceMotion ? nil : .easeOut(duration: 0.16)) { clockOpen.toggle() }
                }
            }
            let refreshing = store.isRefreshing || (settings.antigravityEnabled && antigravity.isRefreshing)
            Button {
                Task { await refreshAgents([store, antigravity], enabled: settings.enabledAgents) }
            } label: {
                Group {
                    if refreshing {
                        ProgressView().controlSize(.mini).tint(active.accent)
                    } else {
                        PanelToolbarIcon(kind: .refresh, size: 15)
                    }
                }.frame(width: 26, height: 26)
            }
            .buttonStyle(PanelToolbarButtonStyle())
            .disabled(store.isRefreshing && (!settings.antigravityEnabled || antigravity.isRefreshing))
            .help(AgentL10n.text(.refreshAll, language))
            .accessibilityLabel(AgentL10n.text(.refreshAll, language))
            .accessibilityIdentifier("panel-refresh")
        }
    }

    private func emailButton(_ email: String) -> some View {
        let value = isEmailRevealed ? email : EmailPrivacy.masked(email)
        let label = L10n.text(isEmailRevealed ? .hideEmail : .showEmail, language: language)
        return Button { isEmailRevealed.toggle() } label: {
            Text(value).font(.system(size: 9.5, weight: .medium)).foregroundStyle(Color.meterSecondary)
                .lineLimit(1).truncationMode(.middle)
                .contentShape(Rectangle())
        }.buttonStyle(.plain)
            .help(isEmailRevealed ? email : label)
            .accessibilityLabel(label)
            .accessibilityValue(value)
            .accessibilityIdentifier("panel-email")
    }

    private var footer: some View {
        VStack(spacing: 0) {
            PanelRule()
            HStack {
                toolbarButton(.settings, title: L10n.text(.settings, language: language), id: "panel-settings", action: AppActions.openSettings)
                Spacer(minLength: 7)
                TimelineView(.periodic(from: Date(), by: 20)) { context in
                    syncText(at: context.date)
                }
                Spacer(minLength: 7)
                toolbarButton(.power, title: L10n.text(.quit, language: language), id: "panel-quit", action: AppActions.quit)
            }.padding(.horizontal, 12).frame(height: 38)
        }
        .background(Color.meterPanel)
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
            .font(.system(size: 10.5))
            .foregroundStyle(error == nil ? Color.meterSecondary : Color.meterDanger)
            .lineLimit(1).minimumScaleFactor(0.78)
            .help(error ?? value)
            .accessibilityIdentifier("panel-sync-status")
    }

    private func toolbarButton(_ kind: PanelToolbarIcon.Kind, title: String, id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            PanelToolbarIcon(kind: kind, size: 15).frame(width: 26, height: 26)
        }
        .buttonStyle(PanelToolbarButtonStyle())
        .help(title).accessibilityLabel(title).accessibilityIdentifier(id)
    }

    private func resetTransientState() {
        isEmailRevealed = false
        clockOpen = false
    }
}

private struct PanelToolbarButtonStyle: ButtonStyle {
    @State private var hovered = false
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(Color.meterSecondary)
            .background(hovered && isEnabled ? Color.meterHover : .clear, in: RoundedRectangle(cornerRadius: 7.5))
            .opacity(configuration.isPressed ? 0.7 : 1)
            .contentShape(RoundedRectangle(cornerRadius: 7.5))
            .onHover { hovered = $0 }
    }
}

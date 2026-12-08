import SwiftUI

final class SettingsNavigationState: ObservableObject {
    @Published var requestedSection: SettingsSection?
}

#if DEBUG
enum SettingsPreviewDialog { case language, cleanup }
#endif

struct SettingsPanelView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var updateController: UpdateController
    @State private var selectedSection: SettingsSection
    @State private var isLanguagePresented = false
    @State private var cleanupRequest: SettingsCleanupRequest?
    @State private var layoutAgent: AgentKind = .codex
    @State private var agyPathDraft = ""
    private let onUsageCleaned: (() async -> Void)?
    private let initialStorageInfo: StorageInfo?
    private let navigation: SettingsNavigationState
#if DEBUG
    @State private var previewCleanup = false
#endif

    init(initialSection: SettingsSection = .general, initialStorageInfo: StorageInfo? = nil,
         navigation: SettingsNavigationState = SettingsNavigationState(),
         onUsageCleaned: (() async -> Void)? = nil) {
        self.initialStorageInfo = initialStorageInfo
        self.navigation = navigation
        self.onUsageCleaned = onUsageCleaned
        _selectedSection = State(initialValue: initialSection)
    }

#if DEBUG
    init(initialSection: SettingsSection = .general, initialStorageInfo: StorageInfo? = nil,
         previewDialog: SettingsPreviewDialog) {
        self.initialStorageInfo = initialStorageInfo
        self.navigation = SettingsNavigationState()
        self.onUsageCleaned = nil
        _selectedSection = State(initialValue: initialSection)
        _isLanguagePresented = State(initialValue: previewDialog == .language)
        _previewCleanup = State(initialValue: previewDialog == .cleanup)
    }
#endif

    private func text(_ key: String) -> String { SettingsCopy.text(key, language: settings.language) }
    private var hasDialog: Bool { isLanguagePresented || cleanupRequest != nil }
    private var brand: AgentKind { selectedSection == .display ? layoutAgent : settings.activeAgent }

    var body: some View {
        ZStack {
            HStack(spacing: 0) {
                sidebar.frame(width: 164)
                Rectangle().fill(Color.meterBorder).frame(width: 1)
                ScrollView(.vertical) {
                    content.frame(maxWidth: .infinity, alignment: .topLeading)
                }
                .id(selectedSection)
                .scrollIndicators(.automatic)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
            .padding(.trailing, 1)
            .allowsHitTesting(!hasDialog)
            .accessibilityHidden(hasDialog)
            .compositingGroup()
            .blur(radius: hasDialog ? 2.5 : 0)

            if hasDialog {
                Color(red: 18 / 255, green: 22 / 255, blue: 40 / 255).opacity(0.26)
                    .contentShape(Rectangle()).onTapGesture { dismissDialog() }
                if isLanguagePresented {
                    SettingsLanguageDialog(selection: $settings.language, dismiss: dismissDialog)
                } else if let cleanupRequest {
                    SettingsCleanupDialog(request: cleanupRequest, dismiss: dismissDialog)
                }
            }
        }
        .frame(width: 820, height: 620)
        .foregroundStyle(Color.meterPrimary)
        .background(Color.meterPanel)
        .environment(\.meterBrand, brand)
        .tint(brand.accent)
        .focusEffectDisabled()
        .onExitCommand(perform: dismissDialog)
        .onAppear {
            agyPathDraft = settings.agyExecutablePath
#if DEBUG
            if previewCleanup {
                previewCleanup = false
                cleanupRequest = SettingsCleanupRequest(
                    detail: SettingsCopy.cleanupAgeDetail(90, language: settings.language), perform: {})
            }
#endif
        }
        .onReceive(navigation.$requestedSection) { section in
            if let section {
                dismissDialog()
                selectedSection = section
                if section == .display { layoutAgent = settings.activeAgent }
                navigation.requestedSection = nil
            }
        }

    }

    private func dismissDialog() { isLanguagePresented = false; cleanupRequest = nil }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 9) {
                CodexIconView(size: 32)
                VStack(alignment: .leading, spacing: 3) {
                    Text(L10n.appName).font(.system(size: 12, weight: .semibold)).tracking(-0.2).frame(height: 18)
                    Text(L10n.text(.settings, language: settings.language))
                        .font(.system(size: 10)).foregroundStyle(Color.meterSecondary).frame(height: 15)
                }
            }
            .padding(.horizontal, 7).padding(.bottom, 28)
            VStack(spacing: 5) {
                ForEach(SettingsSection.allCases) { section in
                    Button { selectedSection = section } label: {
                        HStack(spacing: 9) {
                            Image(systemName: section.systemImage)
                                .font(.system(size: 15, weight: .regular))
                                .symbolRenderingMode(.monochrome)
                                .frame(width: 18, height: 18)
                                .accessibilityHidden(true)
                            Text(section.title(language: settings.language)).font(.system(size: 12))
                                .lineLimit(1).minimumScaleFactor(0.85)
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 11).frame(height: 37).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(selectedSection == section ? brand.accent : Color.meterPrimary)
                    .background(selectedSection == section ? brand.accentSoft : Color.clear,
                                in: RoundedRectangle(cornerRadius: 8))
                    .accessibilityAddTraits(selectedSection == section ? .isSelected : [])
                    .accessibilityIdentifier("settings-section-\(section.rawValue)")
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.leading, 11).padding(.trailing, 9).padding(.top, 25).padding(.bottom, 16)
        .frame(maxHeight: .infinity)
        .background {
            Color.meterControl.overlay(alignment: .topLeading) {
                RadialGradient(colors: [brand.wash, .clear], center: .topLeading, startRadius: 0, endRadius: 230)
            }
        }
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: selectedSection == .updates ? 26 : 23) {
            VStack(alignment: .leading, spacing: 7) {
                Text(selectedSection.title(language: settings.language))
                    .font(.system(size: 22, weight: .semibold)).tracking(-0.6)
                    .frame(height: 28.6, alignment: .leading)

            }
            Group {
                switch selectedSection {
                case .general: generalSettings
                case .menuBar: menuBarSettings
                case .display: displaySettings
                case .fonts: FontSettingsView()
                case .refresh: refreshSettings
                case .data: DataSettingsView(initialInfo: initialStorageInfo, onCleanupRequest: { cleanupRequest = $0 },
                                             onUsageCleaned: onUsageCleaned)
                case .updates: updateSettings
                }
            }
        }
        .padding(.horizontal, 30).padding(.top, 29).padding(.bottom, 28)
    }

    private var generalSettings: some View {
        VStack(alignment: .leading, spacing: 16) {
            SettingsCard {
                Text(text("startup")).font(.system(size: 13, weight: .semibold))
                    .frame(height: 19.5)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 15).padding(.horizontal, 16).padding(.bottom, 12)
                HStack(spacing: 8) {
                    startupButton("manual")
                    startupButton("login")
                    startupButton("codex")
                }.padding(.horizontal, 16).padding(.bottom, 14)
            }
            SettingsCard {
                SettingsRow(title: L10n.text(.appearance, language: settings.language), detail: text("appearanceDetail")) {
                    appearanceControl
                }
                SettingsDivider()
                SettingsRow(title: L10n.text(.language, language: settings.language), detail: text("languageDetail")) {
                    Button { isLanguagePresented = true } label: {
                        HStack {
                            Text(settings.language.nativeName)
                            Spacer()
                            Image(systemName: "chevron.down").font(.system(size: 9))
                        }.font(.system(size: 11)).padding(.horizontal, 10).frame(width: 175, height: 34)
                            .background(Color.meterCard, in: RoundedRectangle(cornerRadius: 8))
                            .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.meterBorder, lineWidth: 1))
                    }
                    .buttonStyle(.plain).accessibilityIdentifier("settings-language")
                }
            }
            antigravitySettings
            QuotaStatusSettingsView()
            if let error = settings.launchAtLoginErrorDescription ?? settings.followCodexAppErrorDescription {
                startupMessage(title: text("startupError"), detail: error, isError: true)
            } else if settings.followCodexAppRequiresApproval {
                startupMessage(title: text("approval"),
                               detail: L10n.text(.followCodexAppApprovalHint, language: settings.language), isError: false)
            } else if settings.followCodexApp {
                SettingsNote(text: text("startupNote"))
            }
        }
    }

    private var startupMode: String { settings.followCodexApp ? "codex" : settings.launchAtLogin ? "login" : "manual" }
    private func startupButton(_ mode: String) -> some View {
        let selected = startupMode == mode
        return Button {
            switch mode {
            case "codex": settings.followCodexApp = true
            case "login": settings.launchAtLogin = true
            default:
                if settings.followCodexApp { settings.followCodexApp = false }
                if settings.launchAtLogin { settings.launchAtLogin = false }
            }
        } label: {
            HStack(alignment: .top, spacing: 7) {
                Circle().fill(Color.meterCard)
                    .overlay(Circle().strokeBorder(selected ? brand.accent : Color.meterBorder,
                                                   lineWidth: selected ? 4 : 1))
                    .frame(width: 13, height: 13).padding(.top, 1)
                VStack(alignment: .leading, spacing: 5) {
                    Text(text(mode)).font(.system(size: 11, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.7).frame(height: 16.5)
                    Text(text(mode + "Detail")).font(.system(size: 9)).foregroundStyle(Color.meterSecondary)
                        .lineLimit(1).minimumScaleFactor(0.7).frame(height: 13.5)
                }
                Spacer(minLength: 0)
            }
            .padding(.vertical, 10).padding(.horizontal, 9)
            .padding(1)
            .frame(maxWidth: .infinity, minHeight: 53, alignment: .leading)
            .background(selected ? brand.accentSoft : Color.meterCard, in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(selected ? brand.accent : Color.meterBorder, lineWidth: 1))
        }
        .buttonStyle(.plain).accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var appearanceControl: some View {
        HStack(spacing: 2) {
            ForEach(AppAppearance.allCases) { appearance in
                Button { settings.appearance = appearance } label: {
                    Text(appearance == .system ? text("appearanceAuto") : L10n.appearanceTitle(appearance, language: settings.language))
                        .font(.system(size: 11))
                        .foregroundStyle(settings.appearance == appearance ? Color.meterPrimary : Color.meterSecondary)
                        .padding(.horizontal, 13).padding(.vertical, 6)
                        .background(settings.appearance == appearance ? Color.meterPanel : .clear,
                                    in: RoundedRectangle(cornerRadius: 5))
                        .shadow(color: .black.opacity(settings.appearance == appearance ? 0.07 : 0), radius: 1.5, y: 1)
                }.buttonStyle(.plain).accessibilityAddTraits(settings.appearance == appearance ? .isSelected : [])
            }
        }
        .padding(3).background(Color.meterCard, in: RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.meterBorder, lineWidth: 1))
    }

    private func startupMessage(title: String, detail: String, isError: Bool) -> some View {
        HStack(alignment: .top, spacing: 11) {
            Text("!").font(.system(size: 12)).frame(width: 23, height: 23)
                .foregroundStyle(isError ? SettingsPalette.danger : brand.accent)
                .background(isError ? SettingsPalette.danger.opacity(0.1) : brand.accentSoft, in: Circle())
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.system(size: 12, weight: .semibold))
                Text(detail).font(.system(size: 10)).foregroundStyle(Color.meterSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(14).background(Color.meterPanel, in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Color.meterBorder, lineWidth: 1))
    }

    private var antigravitySettings: some View {
        let language = settings.language
        let enabled = AgentL10n.text(.antigravityEnabled, language)
        let path = AgentL10n.text(.agyPath, language)
        return SettingsCard {
            SettingsRow(title: enabled, detail: "") {
                Toggle(enabled, isOn: $settings.antigravityEnabled).toggleStyle(SettingsSwitchStyle())
            }
            SettingsDivider()
            SettingsRow(title: path, detail: "") {
                HStack(spacing: 8) {
                    TextField(path, text: $agyPathDraft,
                              prompt: Text(AgentL10n.text(.autoDetect, language)))
                        .textFieldStyle(.plain)
                        .font(.system(size: 11, design: .monospaced))
                        .padding(.horizontal, 10)
                        .frame(minWidth: 130, idealWidth: 185, maxWidth: 200)
                        .frame(height: 32.5)
                        .background(Color.meterCard, in: RoundedRectangle(cornerRadius: 8))
                        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.meterBorder, lineWidth: 1))
                        .onSubmit(saveAGYPath)
                        .accessibilityIdentifier("settings-agy-path")
                    Button(AgentL10n.text(.save, language), action: saveAGYPath)
                        .buttonStyle(SettingsButtonStyle(kind: .primary))
                        .fixedSize()
                        .disabled(agyPathDraft.trimmingCharacters(in: .whitespacesAndNewlines) == settings.agyExecutablePath)
                }
            }
        }
    }

    private func saveAGYPath() {
        let path = agyPathDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        if settings.agyExecutablePath != path { settings.agyExecutablePath = path }
        agyPathDraft = path
    }

    private var menuBarSettings: some View {
        let language = settings.language
        let sourceTitle = AgentL10n.text(.menuSource, language)
        return SettingsCard {
            SettingsRow(title: sourceTitle, detail: "") {
                SettingsSelect(title: sourceTitle,
                               selection: Binding(get: { settings.antigravityEnabled ? settings.menuBarSource : .codex },
                                                  set: { settings.menuBarSource = $0 }),
                               options: settings.antigravityEnabled ? MenuBarSource.allCases : [.codex],
                               width: 209) { AgentL10n.menuBar($0, language) }
                    .accessibilityIdentifier("settings-menu-source")
            }
            SettingsDivider()
            VStack(spacing: 13) {
                HStack {
                    Text(text("iconSize")).font(.system(size: 13, weight: .semibold))
                    Spacer()
                    Text("\(Int(settings.menuBarIconSize)) pt").font(.system(size: 15)).monospacedDigit()
                        .foregroundStyle(brand.accent)
                }
                SettingsSlider(value: $settings.menuBarIconSize, range: AppSettings.menuBarIconSizeRange,
                               step: 1, label: text("iconSize"))
            }.padding(18)
        }
    }

    private var displaySettings: some View {
        let clock = text("pacificClock")
        let modules = settings.panelOrder(for: layoutAgent)
        return VStack(alignment: .leading, spacing: 13) {
            SettingsCard {
                SettingsRow(title: clock, detail: "") {
                    Toggle(clock, isOn: $settings.showPacificClockCard).toggleStyle(SettingsSwitchStyle())
                        .accessibilityIdentifier("settings-pacific-clock")
                }
            }
            HStack(spacing: 5) {
                ForEach(AgentKind.allCases) { agent in
                    let active = layoutAgent == agent
                    Button { layoutAgent = agent } label: {
                        HStack(spacing: 6) {
                            AgentGlyph(agent: agent)
                            Text(agent.title).font(.system(size: 12, weight: .semibold))
                        }
                        .padding(.horizontal, 12).padding(.vertical, 7)
                        .foregroundStyle(active ? agent.accent : Color.meterSecondary)
                        .background(active ? agent.accentSoft : Color.meterControl, in: RoundedRectangle(cornerRadius: 7))
                    }.buttonStyle(PanelPressStyle()).accessibilityAddTraits(active ? .isSelected : [])
                }
            }
            SettingsCard {
                ForEach(Array(modules.enumerated()), id: \.element) { index, card in
                    if index > 0 { SettingsDivider() }
                    moduleRow(card, index: index, order: modules)
                        .draggable("codex-meter:\(card.rawValue)")
                        .dropDestination(for: String.self) { items, _ in
                            guard let payload = items.first, payload.hasPrefix("codex-meter:"),
                                  let source = AgentPanelCard(rawValue: String(payload.dropFirst("codex-meter:".count))),
                                  modules.contains(source), source != card else { return false }
                            settings.movePanelCard(source, to: card, for: layoutAgent)
                            return true
                        }
                }
            }
            if layoutAgent == .codex, settings.isPanelCardVisible(.codexHistory) {
                SettingsCard {
                    SettingsRow(title: text("defaultPeriod"), detail: "") {
                        SettingsSelect(title: text("defaultPeriod"), selection: $settings.usageStatisticsPeriod,
                                       options: UsagePeriod.statisticsPeriods) { SettingsCopy.period($0, language: settings.language) }
                    }
                    SettingsDivider()
                    SettingsRow(title: text("displayRange"), detail: "") {
                        SettingsSelect(title: text("displayRange"),
                                       selection: Binding(get: { settings.usageStatisticsRange(for: settings.usageStatisticsPeriod) },
                                                          set: { settings.setUsageStatisticsRange($0, for: settings.usageStatisticsPeriod) }),
                                       options: settings.usageStatisticsPeriod.ranges) {
                            SettingsCopy.range($0, period: settings.usageStatisticsPeriod, language: settings.language)
                        }
                    }
                }
            }
        }.animation(reduceMotion ? nil : .easeOut(duration: 0.18), value: modules)
    }

    private func moduleRow(_ card: AgentPanelCard, index: Int, order: [AgentPanelCard]) -> some View {
        let title = AgentL10n.card(card, settings.language)
        return HStack(spacing: 11) {
            Image(systemName: "line.3.horizontal").foregroundStyle(Color.meterTertiary)
                .font(.system(size: 11)).frame(width: 16).accessibilityHidden(true)
            Text(title).font(.system(size: 13, weight: .semibold))
            Spacer(minLength: 0)
            HStack(spacing: 1) {
                moveButton("chevron.up", offset: -1, card: card, index: index, order: order, label: text("moveUp") + " " + title)
                moveButton("chevron.down", offset: 1, card: card, index: index, order: order, label: text("moveDown") + " " + title)
            }
            Toggle(title, isOn: Binding(get: { settings.isPanelCardVisible(card) },
                                        set: { settings.setPanelCardVisible(card, $0) }))
                .toggleStyle(SettingsSwitchStyle())
                .accessibilityIdentifier("settings-visible-\(card.rawValue)")
        }.padding(.horizontal, 16).padding(.vertical, 10).frame(minHeight: 49)
    }

    private func moveButton(_ symbol: String, offset: Int, card: AgentPanelCard, index: Int, order: [AgentPanelCard], label: String) -> some View {
        let to = index + offset
        return Button {
            guard order.indices.contains(to) else { return }
            settings.movePanelCard(card, to: order[to], for: layoutAgent)
        } label: {
            Image(systemName: symbol).font(.system(size: 9, weight: .semibold)).frame(width: 25, height: 26)
                .contentShape(Rectangle())
        }
        .buttonStyle(PanelPressStyle())
        .foregroundStyle(order.indices.contains(to) ? Color.meterSecondary : Color.meterTertiary.opacity(0.45))
        .disabled(!order.indices.contains(to))
        .accessibilityLabel(label)
    }

    private var refreshSettings: some View {
        VStack(spacing: 16) {
            SettingsCard {
                SettingsRow(title: text("refreshTitle"), detail: text("refreshDetail")) {
                    SettingsSelect(title: text("refreshTitle"), selection: $settings.automaticRefreshInterval,
                                   options: AutomaticRefreshInterval.allCases) {
                        L10n.refreshIntervalTitle($0, language: settings.language)
                    }
                }
                if settings.automaticRefreshInterval == .custom {
                    SettingsDivider()
                    SettingsRow(title: text("refreshCustom"), detail: text("refreshCustomDetail")) {
                        HStack(spacing: 8) {
                            SettingsNumberField(title: text("refreshCustom"), value: $settings.customRefreshIntervalMinutes, range: 1...1440)
                            Text(text("minuteUnit")).font(.system(size: 11)).foregroundStyle(Color.meterSecondary)
                        }
                    }
                }
            }

        }
    }

    private var updateSettings: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(spacing: 0) {
                HStack(spacing: 18) {
                    CodexIconView(size: 64)
                    VStack(alignment: .leading, spacing: 6) {
                        Text(L10n.appName).font(.system(size: 24, weight: .semibold)).tracking(-0.8).frame(height: 31.2)
                        Text(text("appDescription")).font(.system(size: 12)).foregroundStyle(Color.meterSecondary)
                            .fixedSize(horizontal: false, vertical: true).frame(minHeight: 19.8)
                    }
                    Spacer(minLength: 0)
                }.padding(.vertical, 28).padding(.horizontal, 24)
                SettingsDivider().opacity(0.8)
                HStack(spacing: 10) {
                    Text(L10n.updateText(.currentVersion, language: settings.language)).foregroundStyle(Color.meterSecondary)
                    Text(updateController.currentVersion).fontWeight(.medium).monospacedDigit()
                    Spacer()
                }
                .font(.system(size: 12)).padding(.horizontal, 24).frame(height: 44)
                .background(Color.meterCard.opacity(0.65))
            }
            .padding(1)
            .background(LinearGradient(stops: [.init(color: brand.accentSoft, location: 0), .init(color: .meterCard, location: 0.65)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing))
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Color.meterBorder, lineWidth: 1))

            HStack(spacing: 16) {
                HStack(spacing: 12) {
                    updateSymbol
                    VStack(alignment: .leading, spacing: 4) {
                        Text(updateTitle).font(.system(size: 13, weight: .semibold))
                        if !updateDetail.isEmpty {
                            Text(updateDetail).font(.system(size: 11)).foregroundStyle(Color.meterSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    Spacer(minLength: 0)
                }
                Button { updateController.checkManually() } label: { Text(updateButtonTitle).frame(minWidth: 60) }
                    .buttonStyle(SettingsButtonStyle(kind: .primary))
                    .disabled(updateController.state == .checking || !updateController.isUpdateCheckingEnabled)
                    .accessibilityIdentifier("settings-check-update")
            }
            .padding(.horizontal, 20).padding(.vertical, 21).frame(minHeight: 102)
            .background(Color.meterCard, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(updateController.state == .failed ? SettingsPalette.danger.opacity(0.4) : Color.meterBorder, lineWidth: 1))
            HStack(spacing: 24) {
                projectLink(text("projectHome"), url: "https://github.com/JTXYH/codex-meter")
                projectLink(text("reportIssue"), url: "https://github.com/JTXYH/codex-meter/issues")
            }.frame(height: 19.5).padding(2)
        }
    }

    private func projectLink(_ title: String, url: String) -> some View {
        Link(destination: URL(string: url)!) {
            HStack(spacing: 4) { Text(title); Text("↗").font(.system(size: 12)) }
        }.font(.system(size: 11)).foregroundStyle(Color.meterSecondary)
    }

    private var updateSymbol: some View {
        Group {
            if updateController.state == .checking { ProgressView().controlSize(.small) }
            else {
                Image(systemName: updateController.state == .failed ? "exclamationmark" : updateController.state == .upToDate ? "checkmark" : updateIsAvailable ? "arrow.down" : "arrow.clockwise")
                    .font(.system(size: 19))
            }
        }
        .foregroundStyle(updateController.state == .failed ? SettingsPalette.danger : updateController.state == .upToDate ? SettingsPalette.success : Color.meterSecondary)
        .frame(width: 35, height: 35)
        .background(updateController.state == .failed ? SettingsPalette.danger.opacity(0.09) : updateController.state == .upToDate ? SettingsPalette.success.opacity(0.1) : Color.meterPanel,
                    in: RoundedRectangle(cornerRadius: 10))
    }
    private var updateIsAvailable: Bool { if case .available = updateController.state { true } else { false } }
    private var updateTitle: String {
        guard updateController.isUpdateCheckingEnabled else { return text("developmentVersion") }
        return switch updateController.state {
        case .idle: text("appUpdates")
        case .checking: L10n.updateText(.checkingForUpdates, language: settings.language)
        case .upToDate: L10n.updateText(.upToDate, language: settings.language)
        case .available: text("updateAvailable")
        case .failed: L10n.updateText(.updateCheckFailed, language: settings.language)
        }
    }
    private var updateDetail: String {
        guard updateController.isUpdateCheckingEnabled else { return L10n.updateText(.debugBuildUpdateHint, language: settings.language) }
        return switch updateController.state {
        case .idle: ""
        case .checking: text("updateConnecting")
        case .upToDate: text("updateLatestDetail")
        case .available: text("updateAvailableDetail")
        case .failed: text("updateRetryDetail")
        }
    }
    private var updateButtonTitle: String {
        switch updateController.state {
        case .checking: L10n.updateText(.checkingForUpdates, language: settings.language)
        case .available: text("updateDownload")
        case .failed: text("updateRetry")
        default: L10n.updateText(.checkForUpdates, language: settings.language)
        }
    }
}

enum SettingsSection: String, CaseIterable, Identifiable {
    case general, menuBar, display, fonts, refresh, data, updates
    var id: String { rawValue }
    private var key: String {
        switch self {
        case .general: "general"
        case .menuBar: "menu"
        case .display: "layout"
        case .fonts: "fonts"
        case .refresh: "refresh"
        case .data: "data"
        case .updates: "updates"
        }
    }
    var systemImage: String {
        switch self {
        case .general: "gearshape"
        case .menuBar: "menubar.rectangle"
        case .display: "square.grid.2x2"
        case .fonts: "textformat.size"
        case .refresh: "arrow.clockwise"
        case .data: "internaldrive"
        case .updates: "info.circle"
        }
    }
    func title(language: AppLanguage) -> String {
        SettingsCopy.text(key, language: language)
    }
    func sidebarTitle(language: AppLanguage) -> String { title(language: language) }
    func hint(language: AppLanguage) -> String {
        SettingsCopy.text(key + "Hint", language: language)
    }
}

private struct SettingsLanguageDialog: View {
    @Environment(\.meterBrand) private var brand
    @Binding var selection: AppLanguage
    let dismiss: () -> Void
    @State private var query = ""
    @FocusState private var isFocused: Bool
    private var filtered: [AppLanguage] {
        let normalized = query.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: .current)
        return AppLanguage.allCases.filter { language in
            normalized.isEmpty || language.searchTerms.contains { $0.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: .current).contains(normalized) }
        }
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(L10n.text(.language, language: selection)).font(.system(size: 17, weight: .semibold))
                Spacer()
                Button(action: dismiss) { Image(systemName: "xmark").font(.system(size: 12)).frame(width: 24, height: 24) }
                    .buttonStyle(.plain).foregroundStyle(Color.meterTertiary)
                    .accessibilityLabel(SettingsCopy.text("close", language: selection))
            }.frame(height: 25.5).padding(.bottom, 20)
            TextField("", text: $query,
                      prompt: Text(L10n.text(.searchLanguage, language: selection)).foregroundStyle(Color.meterSecondary))
                .textFieldStyle(.plain).font(.system(size: 13)).padding(.horizontal, 9).frame(height: 33.5)
                .background(Color.meterCard, in: RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.meterBorder, lineWidth: 1))
                .focused($isFocused)
            ScrollView {
                VStack(spacing: 3) {
                    ForEach(filtered) { language in
                        Button { selection = language; dismiss() } label: {
                            HStack(spacing: 8) {
                                Text(language.nativeName).font(.system(size: 12, weight: .medium))
                                Spacer()
                                Text(language.rawValue).font(.system(size: 9)).foregroundStyle(Color.meterTertiary)
                                if selection == language { Image(systemName: "checkmark").font(.system(size: 12)).foregroundStyle(brand.accent) }
                            }.padding(.horizontal, 10).frame(height: 42).contentShape(Rectangle())
                        }.buttonStyle(.plain)
                    }
                    if filtered.isEmpty {
                        Text(L10n.text(.noLanguagesFound, language: selection)).font(.system(size: 11))
                            .foregroundStyle(Color.meterSecondary).frame(maxWidth: .infinity).padding(.vertical, 25)
                    }
                }
            }.frame(height: filtered.isEmpty ? 68.15 : min(280, CGFloat(filtered.count * 42 + max(0, filtered.count - 1) * 3))).padding(.top, 13)
        }
        .padding(20).padding(1).frame(width: 340)
        .background(Color.meterCard, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Color.meterBorder, lineWidth: 1))
        .shadow(color: .black.opacity(0.2), radius: 30, y: 15)
        .onAppear { isFocused = true }
    }
}

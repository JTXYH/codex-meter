import AppKit
import SwiftUI

@MainActor
final class SettingsWindowController {
    static let shared = SettingsWindowController()

    private var window: NSWindow?
    private let navigation = SettingsNavigationState()

    private init() {}

    func show(section: SettingsSection? = nil) {
        MenuBarPanelController.shared.closePanel()
        if let section { navigation.requestedSection = section }
        let settingsWindow = window ?? makeWindow()

        if settingsWindow.isMiniaturized {
            settingsWindow.deminiaturize(nil)
        }

        NSApplication.shared.activate(ignoringOtherApps: true)
        settingsWindow.orderFrontRegardless()
        settingsWindow.makeKey()
    }

    private func makeWindow() -> NSWindow {
        let rootView = SettingsPanelView(navigation: navigation, onUsageCleaned: { await AntigravityStore.shared.didCleanUsage() })
            .environmentObject(AppSettings.shared)
            .environmentObject(UsageStore.shared)
            .environmentObject(UpdateController.shared)

        let controller = NSHostingController(rootView: rootView)
        controller.sizingOptions = [.minSize]
        let settingsWindow = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 820, height: 620),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        settingsWindow.title = SettingsSection.general.title(language: AppSettings.shared.language)
        settingsWindow.toolbarStyle = .unified
        settingsWindow.contentViewController = controller
        settingsWindow.isReleasedWhenClosed = false
        settingsWindow.collectionBehavior = [.moveToActiveSpace]
        settingsWindow.setContentSize(NSSize(width: 820, height: 620))
        settingsWindow.center()
        settingsWindow.setFrameAutosaveName("CodexMeter.SettingsWindow")
        window = settingsWindow
        return settingsWindow
    }
}

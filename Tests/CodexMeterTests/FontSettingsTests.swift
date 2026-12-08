import AppKit
import SwiftUI
import Testing
@testable import CodexMeter

struct FontSettingsTests {
    @Test @MainActor
    func persistsScopesInSQLiteAndKeepsQuotaIndependent() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("settings.sqlite")
        let originalAppearance = NSApplication.shared.appearance
        defer { NSApplication.shared.appearance = originalAppearance }
        let settings = makeSettings(try SQLiteStore(url: url))
        #expect(settings.fontSettings.sizes(for: nil) == MeterFontSizes())
        settings.fontSettings.setSize(22, role: .value, section: .quota)
        settings.fontSettings.setSize(14, role: .value, section: nil)
        settings.fontSettings.setSize(19, role: .value, section: .activityOverview)
        settings.fontSettings.setSize(9.5, role: .detail, section: nil)

        let restored = makeSettings(try SQLiteStore(url: url))
        #expect(restored.fontSettings.sizes(for: .quota).value == 22)
        #expect(restored.fontSettings.sizes(for: .activityOverview).value == 19)
        #expect(restored.fontSettings.sizes(for: .activityOverview).detail == 9.5)
        #expect(restored.fontSettings.sizes(for: .monthlyUsage).value == 14)
        #expect(restored.fontSettings.quota.detail == 10)

        restored.fontSettings.applyToContentCards(from: .activityOverview)
        #expect(DashboardSection.allCases.filter { $0 != .quota }.allSatisfy {
            restored.fontSettings.sizes(for: $0).value == 19
        })
        #expect(restored.fontSettings.quota.value == 22)
        restored.fontSettings.reset(section: .quota)
        #expect(restored.fontSettings.quota == MeterFontSizes())
        #expect(restored.fontSettings.content.value == 19)
        restored.fontSettings.setSize(23, role: .value, section: .quota)
        restored.fontSettings.reset(section: nil)
        #expect(restored.fontSettings.content == MeterFontSizes())
        #expect(restored.fontSettings.overrides.isEmpty)
        #expect(restored.fontSettings.quota.value == 23)
    }

    @Test @MainActor
    func handlesCorruptStorageAndInvalidSizes() throws {
        let database = try SQLiteStore()
        let preferences = SQLitePreferences(database: database)
        let originalAppearance = NSApplication.shared.appearance
        defer { NSApplication.shared.appearance = originalAppearance }
        preferences.set(Data("invalid json".utf8), forKey: "meterFontSettings")
        let settings = makeSettings(database)
        #expect(settings.fontSettings == MeterFontSettings())
        settings.fontSettings.setSize(1_000, role: .value, section: .quota)
        settings.fontSettings.setSize(-20, role: .title, section: nil)
        settings.fontSettings.setSize(.nan, role: .detail, section: .activityOverview)
        settings.fontSettings.setSize(11.7, role: .detail, section: .monthlyUsage)
        let restored = makeSettings(database)
        #expect(restored.fontSettings.quota.value == 24)
        #expect(restored.fontSettings.content.title == 9)
        #expect(restored.fontSettings.sizes(for: .activityOverview).detail == 10)
        #expect(restored.fontSettings.sizes(for: .monthlyUsage).detail == 11.5)
    }

    @Test @MainActor
    func fontRolesRenderFromTheSelectedScope() throws {
        let originalAppearance = NSApplication.shared.appearance
        defer { NSApplication.shared.appearance = originalAppearance }
        let settings = makeSettings(try SQLiteStore())
        func renderedHeight(_ section: DashboardSection) throws -> CGFloat {
            let sample = VStack(alignment: .leading, spacing: 8) {
                Text("Usage").meterText(.title)
                Text("123,456").meterText(.value)
                Text("Updated now").meterText(.detail)
            }
            .meterTypography(for: section)
            .environmentObject(settings)
            return try #require(ImageRenderer(content: sample).nsImage).size.height
        }
        let contentBefore = try renderedHeight(.activityOverview)
        let quotaBefore = try renderedHeight(.quota)
        settings.fontSettings.setSize(24, role: .value, section: .activityOverview)
        #expect(try renderedHeight(.activityOverview) > contentBefore)
        #expect(try renderedHeight(.quota) == quotaBefore)
        settings.fontSettings.setSize(18, role: .title, section: .quota)
        #expect(try renderedHeight(.quota) > quotaBefore)
    }

    @MainActor private func makeSettings(_ database: SQLiteStore) -> AppSettings {
        AppSettings(defaults: SQLitePreferences(database: database), launchAtLoginManager: FontTestLoginManager())
    }
}

private struct FontTestLoginManager: LaunchAtLoginManaging {
    func setEnabled(_ isEnabled: Bool) throws {}
}

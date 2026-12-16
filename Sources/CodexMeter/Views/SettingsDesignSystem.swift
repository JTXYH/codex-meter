import AppKit
import SwiftUI

enum SettingsPalette {
    static let danger = Color.meterDanger
    static let success = Color.meterSuccess
}

struct SettingsCard<Content: View>: View {
    var radius: CGFloat = 12
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: 0) { content }
            .padding(1)
            .frame(maxWidth: .infinity)
            .background(Color.meterCard, in: RoundedRectangle(cornerRadius: radius))
            .clipShape(RoundedRectangle(cornerRadius: radius))
            .overlay(RoundedRectangle(cornerRadius: radius).strokeBorder(Color.meterBorder, lineWidth: 0.5))
    }
}

struct SettingsDivider: View {
    var body: some View { Divider().padding(.horizontal, 16) }
}

struct SettingsRow<Control: View>: View {
    let title: String
    var detail = ""
    @ViewBuilder var control: Control

    var body: some View {
        HStack(spacing: 15) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.body)
                if !detail.isEmpty {
                    Text(detail).font(.system(size: 11))
                        .foregroundStyle(Color.meterSecondary)
                        .lineSpacing(3).fixedSize(horizontal: false, vertical: true).frame(minHeight: 18)
                }
            }
            Spacer(minLength: 0)
            control
        }
        .padding(.horizontal, 16).padding(.vertical, 11)
        .frame(minHeight: 48)
    }
}

struct SettingsSelect<Value: Hashable>: View {
    let title: String
    @Binding var selection: Value
    let options: [Value]
    var optionTitle: (Value) -> String

    var body: some View {
        Picker(title, selection: $selection) {
            ForEach(options, id: \.self) { item in
                Text(optionTitle(item)).tag(item)
            }
        }
        .pickerStyle(.menu)
        .labelsHidden()
        .fixedSize()
    }
}

struct SettingsSlider: View {
    @Binding var value: Double
    let range: ClosedRange<Double>
    var step: Double = 1
    let label: String

    var body: some View {
        Slider(value: $value, in: range, step: step) { Text(label) }
            .labelsHidden()
            .accessibilityValue(value.formatted(.number.precision(.fractionLength(0...1))))
    }
}

struct SettingsNote: View {
    @Environment(\.meterBrand) private var brand
    let text: String
    var symbol = "arrow.up.right"
    var body: some View {
        HStack(alignment: .top, spacing: 9) {
            Image(systemName: symbol).font(.system(size: 13)).foregroundStyle(brand.accent)
            Text(text).font(.system(size: 10)).foregroundStyle(Color.meterSecondary)
                .lineSpacing(3).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }.padding(2)
    }
}

struct SettingsNumberField: View {
    let title: String
    @Binding var value: Int
    let range: ClosedRange<Int>
    var width: CGFloat = 78

    var body: some View {
        TextField(title, value: $value, format: .number.grouping(.never))
            .monospacedDigit().multilineTextAlignment(.trailing)
            .frame(width: width)
            .onSubmit { value = min(range.upperBound, max(range.lowerBound, value)) }
            .onChange(of: value) { _, newValue in
                value = min(range.upperBound, max(range.lowerBound, newValue))
            }
    }
}

struct SettingsCleanupRequest: Identifiable {
    let id = UUID()
    let detail: String
    let perform: () -> Void
}

struct SettingsCleanupDialog: View {
    @EnvironmentObject private var settings: AppSettings
    let request: SettingsCleanupRequest
    let dismiss: () -> Void
    private func text(_ key: String) -> String { SettingsCopy.text(key, language: settings.language) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Image(systemName: "trash")
                .font(.title2).foregroundStyle(SettingsPalette.danger)
                .padding(.bottom, 14)
            Text(text("cleanupConfirmTitle")).font(.system(size: 17, weight: .semibold)).tracking(-0.3).frame(minHeight: 25.5)
            Text(request.detail).font(.system(size: 11)).foregroundStyle(Color.meterSecondary)
                .lineSpacing(3).frame(minHeight: 18.15).padding(.top, 8).padding(.bottom, 17)
            Text(text("cleanupPreserveShort"))
                .font(.system(size: 11)).foregroundStyle(Color.meterSecondary).lineSpacing(3)
                .frame(minHeight: 18.7).frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 11).padding(.horizontal, 13).padding(1)
                .background(Color.meterPanel, in: RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.meterBorder, lineWidth: 0.5))
            HStack(spacing: 8) {
                Spacer()
                Button(StorageL10n.text(.cancel, language: settings.language), action: dismiss)
                    .buttonStyle(.bordered).keyboardShortcut(.cancelAction)
                Button(text("cleanupConfirm"), role: .destructive) { dismiss(); request.perform() }
                    .buttonStyle(.bordered).tint(SettingsPalette.danger)
            }.padding(.top, 24)
        }
        .padding(24).frame(width: 380)
    }
}

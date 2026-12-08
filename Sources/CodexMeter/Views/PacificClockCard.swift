import SwiftUI

struct PacificClockPill: View {
    @EnvironmentObject private var settings: AppSettings
    let isOpen: Bool
    let toggle: () -> Void

    var body: some View {
        TimelineView(.periodic(from: Calendar.current.startOfMinute(), by: 60)) { context in
            let readout = PacificClockReadout(date: context.date, language: settings.language)
            Button(action: toggle) {
                HStack(spacing: 4.5) {
                    Text("PT").meterText(.detail, size: 9, weight: .semibold).foregroundStyle(Color.meterSecondary)
                    Text(readout.pacificTime.prefix(5)).meterText(.value, size: 10, weight: .semibold, monospaced: true)
                }
                .padding(.horizontal, 7).padding(.vertical, 4)
                .background(Color.meterCard, in: RoundedRectangle(cornerRadius: 7.5))
                .overlay { RoundedRectangle(cornerRadius: 7.5).strokeBorder(Color.meterBorder) }
            }
            .buttonStyle(PanelPressStyle())
            .help(SettingsCopy.text("pacificClock", language: settings.language))
            .accessibilityLabel(SettingsCopy.text("pacificClock", language: settings.language))
            .accessibilityValue(readout.accessibilityValue)
            .accessibilityAddTraits(isOpen ? .isSelected : [])
            .accessibilityIdentifier("pacific-clock")
        }
        .fixedSize()
        .meterTypography(for: .pacificClock)
    }
}

struct PacificClockPopover: View {
    @EnvironmentObject private var settings: AppSettings
    var fixedDate: Date?

    var body: some View {
        Group {
            if let fixedDate { clock(at: fixedDate) }
            else { TimelineView(.periodic(from: Date(), by: 1)) { clock(at: $0.date) } }
        }
        .padding(.horizontal, 13).padding(.vertical, 12)
        .frame(width: 244)
        .background(Color.meterCard, in: RoundedRectangle(cornerRadius: 13))
        .overlay { RoundedRectangle(cornerRadius: 13).strokeBorder(Color.meterBorderStrong) }
        .shadow(color: .black.opacity(0.17), radius: 13, y: 6)
        .meterTypography(for: .pacificClock)
        .accessibilityIdentifier("pacific-clock-popover")
    }

    private func clock(at date: Date) -> some View {
        let language = settings.language
        let readout = PacificClockReadout(date: date, language: language)
        return
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(SettingsCopy.text("pacificClock", language: language)).fontWeight(.semibold)
                    Spacer(minLength: 4)
                    Text(readout.pacificDate).foregroundStyle(Color.meterSecondary)
                }.meterText(.detail, size: 10.5)
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(readout.pacificTime).meterText(.value, size: 22, weight: .bold, monospaced: true)
                    Text(readout.timeZoneAbbreviation).meterText(.detail, size: 10).foregroundStyle(Color.meterSecondary)
                }
                PanelRule()
                HStack {
                    Text(SettingsCopy.text("localTime", language: language)).foregroundStyle(Color.meterSecondary)
                    Spacer(minLength: 4)
                    Text(readout.localTime).monospacedDigit()
                }.meterText(.detail, size: 10.5)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(readout.accessibilityValue)
    }
}

private extension Calendar {
    func startOfMinute() -> Date { dateInterval(of: .minute, for: Date())?.start ?? Date() }
}

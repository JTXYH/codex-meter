import AppKit
import SwiftUI

struct MenuBarReading: Identifiable {
    var id: AgentKind { agent }
    let agent: AgentKind
    let percent: Double?
    let error: String?

    init(agent: AgentKind, percent: Double?, error: String? = nil) {
        self.agent = agent
        self.percent = percent.flatMap { $0.isFinite ? min(max($0, 0), 100) : nil }
        self.error = error
    }

    var hasError: Bool { error != nil }
    var isLow: Bool { (percent ?? 100) < 30 }
    var roundedPercent: Int? { percent.map { Int($0.rounded()) } }
}

struct MenuBarLabelView: View {
    let readings: [MenuBarReading]
    let size: CGFloat

    var body: some View {
        HStack(spacing: 6) {
            MenuBarProgressCapsules(readings: readings, size: size)
            HStack(spacing: 1) {
                ForEach(readings) { reading in
                    if reading.id != readings.first?.id {
                        Text("/").foregroundStyle(Color.primary.opacity(0.45))
                    }
                    let suffix = readings.count == 1 ? "%" : ""
                    let value = reading.roundedPercent.map { "\($0)\(suffix)" } ?? "—"
                    Text(value)
                        .foregroundStyle(reading.hasError || reading.isLow ? Color.meterDanger : Color.primary)
                }
            }
            .font(Font(NSFont.menuBarFont(ofSize: 0)))
            .monospacedDigit()
        }
        .fixedSize()
        .padding(.horizontal, 4)
    }
}

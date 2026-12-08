import SwiftUI

struct MenuBarProgressCapsules: View {
    let readings: [MenuBarReading]
    let size: CGFloat

    var body: some View {
        let height = size * 0.24

        VStack(spacing: size * 0.15) {
            ForEach(readings) { reading in
                Capsule().fill(Color.meterTrack)
                    .overlay(alignment: .leading) {
                        if reading.hasError {
                            Capsule().strokeBorder(
                                Color.meterDanger,
                                style: StrokeStyle(lineWidth: size * 0.075, dash: [size * 0.13, size * 0.1])
                            )
                        } else if let percent = reading.percent, percent > 0 {
                            Capsule().fill(reading.isLow ? Color.meterDanger : reading.agent.accent)
                                .frame(width: max(height / 2, size * CGFloat(percent / 100)))
                        }
                    }
                    .frame(width: size, height: height)
            }
        }
        .frame(width: size, height: size)
    }
}

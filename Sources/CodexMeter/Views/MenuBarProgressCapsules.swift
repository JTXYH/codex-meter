import SwiftUI

struct MenuBarProgressCapsules: View {
    let readings: [MenuBarReading]
    let size: CGFloat

    var body: some View {
        let height = size * 0.24

        VStack(spacing: size * 0.15) {
            ForEach(readings) { reading in
                Capsule().fill(reading.hasError ? Color.meterDangerSoft : Color.menuBarTrack)
                    .overlay(alignment: .leading) {
                        if let percent = reading.percent, percent > 0 {
                            let fill = reading.hasError
                                ? Color.meterDanger.opacity(0.52)
                                : (reading.isLow ? Color.meterDanger : reading.agent.accent)
                            Capsule().fill(fill)
                                .frame(width: max(height / 2, size * CGFloat(percent / 100)))
                        }
                    }
                    .overlay {
                        if reading.hasError {
                            Capsule().strokeBorder(Color.meterDanger.opacity(0.85), lineWidth: 1)
                        } else {
                            Capsule().strokeBorder(Color.menuBarTrackBorder, lineWidth: 0.5)
                        }
                    }
                    .frame(width: size, height: height)
            }
        }
        .frame(width: size, height: size)
    }
}

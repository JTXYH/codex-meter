import AppKit
import SwiftUI
import Testing
@testable import CodexMeter

@MainActor
struct MenuBarProgressCapsuleTests {
    @Test(arguments: [12.0, 18.0, 22.0])
    func rendersOneCenteredCapsuleAtTheSelectedSize(size: CGFloat) throws {
        let bitmap = try render([.init(agent: .antigravity, percent: 84)], size: size)
        #expect(bitmap.pixelsWide == Int(size * 2))
        #expect(bitmap.pixelsHigh == Int(size * 2))

        let fill = try color(bitmap, x: 0.5, y: 0.5)
        #expect(fill.blueComponent > fill.greenComponent)
        let track = try color(bitmap, x: 0.92, y: 0.5)
        expectVisibleTrack(track, scheme: .light)
        #expect(try color(bitmap, x: 0.5, y: 0.30).alphaComponent == 0)
    }

    @Test func stacksCodexAboveAntigravityInBothAppearances() throws {
        let readings: [MenuBarReading] = [.init(agent: .codex, percent: 84),
                                         .init(agent: .antigravity, percent: 72)]
        for scheme: ColorScheme in [.light, .dark] {
            let bitmap = try render(readings, scheme: scheme)
            let codex = try color(bitmap, x: 0.5, y: 0.30)
            let antigravity = try color(bitmap, x: 0.5, y: 0.70)
            #expect(codex.greenComponent > codex.blueComponent)
            #expect(antigravity.blueComponent > antigravity.greenComponent)
            #expect(try color(bitmap, x: 0.5, y: 0.5).alphaComponent == 0)

            let track = try color(bitmap, x: 0.92, y: 0.30)
            expectVisibleTrack(track, scheme: scheme)
        }
    }

    @Test func rendersLowQuotaAsSolidRedAndErrorsWithTintedFillAndSolidBorders() throws {
        let bitmap = try render([.init(agent: .codex, percent: 1),
                                 .init(agent: .antigravity, percent: 72, error: "Refresh failed")])
        let low = try color(bitmap, x: 0.06, y: 0.30)
        #expect(isRed(low))

        let cachedFill = try color(bitmap, x: 0.68, y: 0.70)
        let errorTrack = try color(bitmap, x: 0.77, y: 0.70)
        #expect(cachedFill.redComponent > cachedFill.greenComponent + 0.15)
        #expect(cachedFill.greenComponent > low.greenComponent + 0.15)
        #expect(cachedFill.greenComponent < errorTrack.greenComponent - 0.15)
        #expect(errorTrack.redComponent > errorTrack.greenComponent + 0.05 && errorTrack.greenComponent > 0.85)

        let uncached = try render([.init(agent: .codex, percent: nil, error: "Refresh failed"),
                                   .init(agent: .antigravity, percent: 0, error: "Refresh failed")])
        for y in [0.30, 0.70] {
            #expect(try color(uncached, x: 0.08, y: y) == errorTrack)
        }

        for (image, centerY) in [(bitmap, 0.70), (uncached, 0.30), (uncached, 0.70)] {
            for y in [centerY - 0.09, centerY + 0.09] {
                let edge = try stride(from: 0.20, through: 0.80, by: 1 / Double(image.pixelsWide)).map { x in
                    try color(image, x: x, y: y)
                }
                #expect(edge.allSatisfy(isRed), "Expected a continuous red edge at y: \(y)")
            }
            #expect(isRed(try color(image, x: 0.01, y: centerY)))
            #expect(isRed(try color(image, x: 0.99, y: centerY)))
        }

        for scheme: ColorScheme in [.light, .dark] {
            let empty = try render([.init(agent: .codex, percent: 0), .init(agent: .antigravity, percent: nil)],
                                   scheme: scheme)
            for y in [0.30, 0.70] {
                let track = try color(empty, x: 0.06, y: y)
                expectVisibleTrack(track, scheme: scheme)
                for x in [0.01, 0.99] {
                    let border = try color(empty, x: x, y: y)
                    #expect(border.alphaComponent > track.alphaComponent + 0.04)
                }
            }
        }
    }

    private func render(_ readings: [MenuBarReading], size: CGFloat = 22,
                        scheme: ColorScheme = .light) throws -> NSBitmapImageRep {
        let renderer = ImageRenderer(content: MenuBarProgressCapsules(readings: readings, size: size)
            .environment(\.colorScheme, scheme))
        renderer.scale = 2
        return NSBitmapImageRep(cgImage: try #require(renderer.cgImage))
    }

    private func color(_ bitmap: NSBitmapImageRep, x: Double, y: Double) throws -> NSColor {
        try #require(bitmap.colorAt(x: Int(x * Double(bitmap.pixelsWide)), y: Int(y * Double(bitmap.pixelsHigh)))?
            .usingColorSpace(.sRGB))
    }

    private func expectVisibleTrack(_ track: NSColor, scheme: ColorScheme) {
        let expectedAlpha: CGFloat = scheme == .dark ? 0.22 : 0.13
        #expect(abs(track.alphaComponent - expectedAlpha) < 0.02)

        let background: CGFloat = scheme == .dark ? 0 : 1
        let channels = [track.redComponent, track.greenComponent, track.blueComponent].map {
            $0 * track.alphaComponent + background * (1 - track.alphaComponent)
        }
        #expect((channels.max() ?? 1) - (channels.min() ?? 0) < 0.03)
        let minimumContrast: CGFloat = scheme == .dark ? 0.18 : 0.10
        #expect(channels.allSatisfy { abs($0 - background) > minimumContrast })
    }

    private func isRed(_ color: NSColor) -> Bool {
        color.redComponent > color.blueComponent + 0.2 && color.redComponent > color.greenComponent + 0.3
    }
}

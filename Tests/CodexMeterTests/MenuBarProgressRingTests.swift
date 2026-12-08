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
        #expect(track.alphaComponent > 0.8 && abs(track.blueComponent - track.redComponent) < 0.1)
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
            #expect(scheme == .dark ? track.alphaComponent < 0.25 : track.alphaComponent > 0.8)
        }
    }

    @Test func rendersLowQuotaAsRedFillAndErrorsAsDashedOutlines() throws {
        let bitmap = try render([.init(agent: .codex, percent: 1),
                                 .init(agent: .antigravity, percent: 72, error: "Refresh failed")])
        let low = try color(bitmap, x: 0.06, y: 0.30)
        #expect(isRed(low))
        let errorCenter = try color(bitmap, x: 0.5, y: 0.70)
        #expect(abs(errorCenter.blueComponent - errorCenter.redComponent) < 0.1)
        let outline = try stride(from: 0.20, through: 0.80, by: 0.05).map { x in
            try color(bitmap, x: x, y: 0.61)
        }
        #expect(outline.contains(where: isRed))
        #expect(outline.contains { abs($0.blueComponent - $0.redComponent) < 0.1 })

        let empty = try render([.init(agent: .codex, percent: 0), .init(agent: .antigravity, percent: nil)])
        for y in [0.30, 0.70] {
            let track = try color(empty, x: 0.06, y: y)
            #expect(track.alphaComponent > 0.8 && abs(track.blueComponent - track.redComponent) < 0.1)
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

    private func isRed(_ color: NSColor) -> Bool {
        color.redComponent > color.blueComponent + 0.2 && color.redComponent > color.greenComponent + 0.3
    }
}

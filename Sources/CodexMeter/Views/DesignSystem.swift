import AppKit
import SwiftUI

private struct MeterBrandKey: EnvironmentKey {
    static let defaultValue: AgentKind = .codex
}

private struct MeterFontSizesKey: EnvironmentKey {
    static let defaultValue = MeterFontSizes()
}

extension EnvironmentValues {
    var meterBrand: AgentKind {
        get { self[MeterBrandKey.self] }
        set { self[MeterBrandKey.self] = newValue }
    }

    var meterFontSizes: MeterFontSizes {
        get { self[MeterFontSizesKey.self] }
        set { self[MeterFontSizesKey.self] = newValue }
    }
}

private struct MeterTextModifier: ViewModifier {
    @Environment(\.meterFontSizes) private var sizes
    let role: MeterTextRole
    var size: CGFloat?
    var weight: Font.Weight = .regular
    var monospaced = false

    func body(content: Content) -> some View {
        let resolvedSize = size.map { $0 * CGFloat(sizes[role] / role.defaultSize) } ?? CGFloat(sizes[role])
        return content.font(.system(size: resolvedSize, weight: weight, design: monospaced ? .monospaced : .default))
            .monospacedDigit()
    }
}

private struct MeterTypographyScope: ViewModifier {
    @EnvironmentObject private var settings: AppSettings
    let section: DashboardSection?

    func body(content: Content) -> some View {
        content.environment(\.meterFontSizes, settings.fontSettings.sizes(for: section))
    }
}

extension View {
    func meterText(_ role: MeterTextRole, size: CGFloat? = nil, weight: Font.Weight = .regular,
                   monospaced: Bool = false) -> some View {
        modifier(MeterTextModifier(role: role, size: size, weight: weight, monospaced: monospaced))
    }

    func meterTypography(for section: DashboardSection? = nil) -> some View {
        modifier(MeterTypographyScope(section: section))
    }
}

func adaptiveMeterColor(light: UInt32, dark: UInt32, lightAlpha: CGFloat = 1, darkAlpha: CGFloat = 1) -> Color {
    Color(nsColor: NSColor(name: nil) { appearance in
        let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        let hex = isDark ? dark : light
        return NSColor(srgbRed: CGFloat((hex >> 16) & 255) / 255,
                       green: CGFloat((hex >> 8) & 255) / 255,
                       blue: CGFloat(hex & 255) / 255, alpha: isDark ? darkAlpha : lightAlpha)
    })
}

extension Color {
    static let meterPanel = adaptiveMeterColor(light: 0xf6f8fc, dark: 0x171922)
    static let meterCard = adaptiveMeterColor(light: 0xffffff, dark: 0x212430)
    static let meterControl = adaptiveMeterColor(light: 0xf4f6fb, dark: 0x292d3b)
    static let meterHover = adaptiveMeterColor(light: 0xedf1f8, dark: 0x303546)
    static let meterPrimary = adaptiveMeterColor(light: 0x0f172a, dark: 0xf3f5fa)
    static let meterSecondary = adaptiveMeterColor(light: 0x526077, dark: 0xa2abc0)
    static let meterTertiary = adaptiveMeterColor(light: 0x8c98ad, dark: 0x6e7890)
    static let meterBorder = adaptiveMeterColor(light: 0x0f172a, dark: 0xffffff, lightAlpha: 0.08, darkAlpha: 0.085)
    static let meterBorderStrong = adaptiveMeterColor(light: 0x0f172a, dark: 0xffffff, lightAlpha: 0.14, darkAlpha: 0.17)
    static let meterTrack = adaptiveMeterColor(light: 0xe7ecf4, dark: 0xffffff, darkAlpha: 0.09)
    static let menuBarTrack = adaptiveMeterColor(light: 0x0f172a, dark: 0xffffff, lightAlpha: 0.13, darkAlpha: 0.22)
    static let menuBarTrackBorder = adaptiveMeterColor(light: 0x0f172a, dark: 0xffffff, lightAlpha: 0.12, darkAlpha: 0.22)
    static let amberAccent = adaptiveMeterColor(light: 0xd97706, dark: 0xfbbf24)
    static let amberText = adaptiveMeterColor(light: 0xb45309, dark: 0xfcd34d)
    static let amberSoft = adaptiveMeterColor(light: 0xfef3c7, dark: 0xfbbf24, darkAlpha: 0.16)
    static let amberRing = adaptiveMeterColor(light: 0xd97706, dark: 0xfbbf24, lightAlpha: 0.42, darkAlpha: 0.44)
    static let amberWash = adaptiveMeterColor(light: 0xf59e0b, dark: 0xfbbf24, lightAlpha: 0.15, darkAlpha: 0.15)
    static let amberStripBackground = adaptiveMeterColor(light: 0xfffbeb, dark: 0xfbbf24, darkAlpha: 0.10)
    static let amberStripBorder = adaptiveMeterColor(light: 0xd97706, dark: 0xfbbf24, lightAlpha: 0.22, darkAlpha: 0.24)
    static let meterDanger = adaptiveMeterColor(light: 0xe11d48, dark: 0xfb7185)
    static let meterDangerSoft = adaptiveMeterColor(light: 0xffe8ee, dark: 0xfb7185, darkAlpha: 0.16)
    static let meterSuccess = adaptiveMeterColor(light: 0x16a34a, dark: 0x4ade80)
    static let meterSuccessSoft = adaptiveMeterColor(light: 0xe7f8ed, dark: 0x4ade80, darkAlpha: 0.14)
}

extension AgentKind {
    var accent: Color {
        switch self {
        case .codex: adaptiveMeterColor(light: 0x059669, dark: 0x34d399)
        case .antigravity: adaptiveMeterColor(light: 0x3b66f5, dark: 0x7c9aff)
        }
    }

    var accentSoft: Color {
        switch self {
        case .codex: adaptiveMeterColor(light: 0xe5f7f0, dark: 0x34d399, darkAlpha: 0.16)
        case .antigravity: adaptiveMeterColor(light: 0xeaf0ff, dark: 0x7c9aff, darkAlpha: 0.16)
        }
    }

    var ring: Color {
        switch self {
        case .codex: adaptiveMeterColor(light: 0x059669, dark: 0x34d399, lightAlpha: 0.34, darkAlpha: 0.44)
        case .antigravity: adaptiveMeterColor(light: 0x3b66f5, dark: 0x7c9aff, lightAlpha: 0.34, darkAlpha: 0.45)
        }
    }

    var wash: Color {
        switch self {
        case .codex: adaptiveMeterColor(light: 0x10b981, dark: 0x34d399, lightAlpha: 0.12, darkAlpha: 0.15)
        case .antigravity: adaptiveMeterColor(light: 0x3b66f5, dark: 0x7c9aff, lightAlpha: 0.12, darkAlpha: 0.16)
        }
    }

    var barColors: [Color] {
        switch self {
        case .codex: [adaptiveMeterColor(light: 0x10b981, dark: 0x34d399),
                      adaptiveMeterColor(light: 0x059669, dark: 0x10b981)]
        case .antigravity: [adaptiveMeterColor(light: 0x6384ff, dark: 0x93adff),
                            adaptiveMeterColor(light: 0x3b66f5, dark: 0x6b8cff)]
        }
    }

    var barGradient: LinearGradient {
        LinearGradient(colors: barColors, startPoint: .leading, endPoint: .trailing)
    }
}

struct AgentGlyph: View {
    let agent: AgentKind
    var size: CGFloat = 12

    var body: some View {
        ZStack {
            if agent == .codex {
                Circle().trim(from: 0.07, to: 0.9)
                    .stroke(style: StrokeStyle(lineWidth: 1.2, lineCap: .round))
                    .rotationEffect(.degrees(-76))
                    .padding(size / 6)
                Circle().frame(width: size / 5, height: size / 5)
            } else {
                Path { path in
                    path.move(to: CGPoint(x: size * 0.5, y: size * 0.12))
                    path.addLine(to: CGPoint(x: size * 0.16, y: size * 0.83))
                    path.addLine(to: CGPoint(x: size * 0.5, y: size * 0.67))
                    path.addLine(to: CGPoint(x: size * 0.84, y: size * 0.83))
                    path.closeSubpath()
                }.stroke(style: StrokeStyle(lineWidth: 1.2, lineCap: .round, lineJoin: .round))
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

private enum CodexIconResource {
    static let image: NSImage? = {
        let packagedBundle = Bundle.main.resourceURL
            .map { $0.appendingPathComponent("CodexMeter_CodexMeter.bundle") }
            .flatMap(Bundle.init(url:))
        return (packagedBundle ?? .module).url(forResource: "CodexIcon", withExtension: "png")
            .flatMap(NSImage.init(contentsOf:))
    }()
}

struct CodexIconView: View {
    let size: CGFloat

    var body: some View {
        Group {
            if let image = CodexIconResource.image {
                Image(nsImage: image).interpolation(.high).resizable().scaledToFit()
            } else { AgentGlyph(agent: .codex, size: size) }
        }
        .frame(width: size, height: size)
        .accessibilityLabel(L10n.appName)
    }
}

struct PanelCard<Content: View>: View {
    @Environment(\.meterBrand) private var brand
    var hero = false
    var heroWash: Color?
    var heroRing: Color?
    @ViewBuilder var content: Content

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 15)
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 15).padding(.vertical, 14)
            .fixedSize(horizontal: false, vertical: true)
            .background {
                shape.fill(Color.meterCard)
                    .overlay {
                        if hero {
                            RadialGradient(colors: [heroWash ?? brand.wash, .clear], center: .topTrailing, startRadius: 0, endRadius: 195)
                                .clipShape(shape)
                        }
                    }
                    .shadow(color: .black.opacity(0.06), radius: 5, y: 2)
            }
            .overlay {
                shape.strokeBorder(hero ? (heroRing ?? brand.ring) : Color.meterBorder, lineWidth: 1)
                    .allowsHitTesting(false)
            }
    }
}

struct PanelBadge: View {
    enum Tone { case neutral, brand, ok, warning, amber }
    @Environment(\.meterBrand) private var brand
    let text: String
    var tone: Tone = .neutral

    var body: some View {
        let colors: (foreground: Color, background: Color) = switch tone {
        case .neutral: (.meterSecondary, .meterControl)
        case .brand: (brand.accent, brand.accentSoft)
        case .ok: (.meterSuccess, .meterSuccessSoft)
        case .amber: (.amberText, .amberSoft)
        case .warning: (.meterDanger, .meterDangerSoft)
        }
        HStack(spacing: 4) {
            if tone == .amber {
                Circle().fill(Color.amberAccent).frame(width: 5, height: 5).accessibilityHidden(true)
            }
            Text(text).meterText(.detail, size: 9.5, weight: .semibold)
        }
            .foregroundStyle(colors.foreground)
            .padding(.horizontal, 6).padding(.vertical, 2)
            .background(colors.background, in: RoundedRectangle(cornerRadius: 5.5))
    }
}

struct PanelBar: View {
    let percent: Double?
    let brand: AgentKind
    var height: CGFloat = 8
    var gradient = true

    var body: some View {
        GeometryReader { geometry in
            let fraction = min(max((percent ?? 0) / 100, 0), 1)
            Capsule().fill(Color.meterTrack)
                .overlay(alignment: .leading) {
                    if fraction > 0 {
                        Capsule().fill(fill).frame(width: geometry.size.width * fraction)
                    }
                }
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }

    private var fill: AnyShapeStyle {
        if (percent ?? 100) < 30 { return AnyShapeStyle(Color.meterDanger) }
        return gradient ? AnyShapeStyle(brand.barGradient) : AnyShapeStyle(brand.accent)
    }
}

struct PanelPressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.82 : 1)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.98 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

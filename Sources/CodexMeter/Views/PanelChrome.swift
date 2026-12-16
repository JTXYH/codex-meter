import AppKit
import SwiftUI

/// A borderless panel has no window material of its own.
struct PanelBackground: View {
    @Environment(\.meterBrand) private var brand
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        if reduceTransparency || contrast == .increased {
            Color.meterPanel
        } else {
            PanelBackdrop()
                .overlay(scheme == .dark ? Color.black.opacity(0.52) : Color.meterPanel.opacity(0.50))
                .overlay {
                    RadialGradient(colors: [brand.wash, .clear], center: .topLeading,
                                   startRadius: 0, endRadius: 320)
                }
                .allowsHitTesting(false)
        }
    }
}

private struct PanelBackdrop: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .popover
        view.blendingMode = .behindWindow
        view.state = .active
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {}
}

/// Keep utility controls neutral even when the panel inherits an agent's tint.
struct PanelToolbarButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.colorSchemeContrast) private var contrast
#if compiler(>=6.2.3)
    @Environment(\.accessibilityShowBorders) private var showBorders
#else
    @Environment(\.accessibilityShowButtonShapes) private var showBorders
#endif
    @State private var hovered = false
    var isSelected = false

    func makeBody(configuration: Configuration) -> some View {
        let highlighted = isEnabled && (hovered || isSelected || configuration.isPressed)
        let shape = RoundedRectangle(cornerRadius: 8, style: .continuous)
        configuration.label
            .foregroundStyle(Color.meterPrimary.opacity(highlighted || contrast == .increased ? 1 : 0.72))
            .frame(minWidth: 28, minHeight: 28)
            .contentShape(Rectangle())
            .background(configuration.isPressed ? Color.meterPrimary.opacity(0.14)
                        : highlighted ? Color.meterHover : .clear, in: shape)
            .overlay {
                if showBorders {
                    shape.strokeBorder(Color.meterSecondary).allowsHitTesting(false)
                }
            }
            .onHover { hovered = $0 }
    }
}

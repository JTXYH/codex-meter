import SwiftUI

struct PanelToolbarIcon: View {
    enum Kind: String {
        case refresh = "arrow.clockwise"
        case settings = "gearshape"
        case power
    }

    let kind: Kind

    var body: some View {
        Image(systemName: kind.rawValue)
            .font(.system(size: 14, weight: .regular))
            .symbolRenderingMode(.monochrome)
            .frame(width: 16, height: 16)
            .accessibilityHidden(true)
    }
}

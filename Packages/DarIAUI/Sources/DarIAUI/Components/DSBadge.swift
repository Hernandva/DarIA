import SwiftUI

/// Square identity badge with an initial, placed at the start of a row to tell providers and machines apart.
public struct DSBadge: View {
    /// Identity colors of the palette. Each one sets the background and the ink of the initial.
    public enum Tint: Sendable {
        case mustard
        case cobalt
        case moss
        case mahogany
    }

    /// Side of the badge, used by `DSListGroup` to align its separators with the text of the row.
    static let size: CGFloat = 29

    private let initial: String
    private let tint: Tint

    public init(_ initial: String, tint: Tint) {
        self.initial = initial
        self.tint = tint
    }

    public var body: some View {
        Text(initial)
            .font(Self.font)
            .foregroundStyle(ink)
            .frame(width: Self.size, height: Self.size)
            .background(background, in: RoundedRectangle(cornerRadius: DSRadius.radiusIcon, style: .continuous))
            .accessibilityHidden(true)
    }
}

private extension DSBadge {
    /// The display face of the type scale, at the size that fits the badge.
    static let font = Font.custom("Permanent Marker", size: 16, relativeTo: .body)

    var background: Color {
        switch tint {
        case .mustard: DSPalette.mustard
        case .cobalt: DSPalette.cobalt
        case .moss: DSPalette.moss
        case .mahogany: DSPalette.mahogany
        }
    }

    var ink: Color {
        tint == .mustard ? DSPalette.onMustard : DSPalette.onIdentity
    }
}

#Preview {
    HStack {
        DSBadge("O", tint: .cobalt)
        DSBadge("C", tint: .mustard)
        DSBadge("G", tint: .moss)
        DSBadge("A", tint: .mahogany)
    }
    .padding()
    .background(DSColor.background)
}

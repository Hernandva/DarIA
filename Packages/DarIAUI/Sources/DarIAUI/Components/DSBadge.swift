import SwiftUI

/// Square identity badge with an initial or an SF Symbol, placed at the start of a row to tell providers and
/// machines apart.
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
    private let systemImage: String?
    private let tint: Tint

    public init(_ initial: String, tint: Tint) {
        self.initial = initial
        self.systemImage = nil
        self.tint = tint
    }

    /// Shows an SF Symbol instead of an initial, for a choice that is not one provider (e.g. «Automatic»).
    public init(systemImage: String, tint: Tint) {
        self.initial = ""
        self.systemImage = systemImage
        self.tint = tint
    }

    public var body: some View {
        content
            .foregroundStyle(ink)
            .frame(width: Self.size, height: Self.size)
            .background(background, in: RoundedRectangle(cornerRadius: DSRadius.radiusIcon, style: .continuous))
            .accessibilityHidden(true)
    }
}

private extension DSBadge {
    /// The display face of the type scale, at the size that fits the badge.
    static let font = Font.custom("Permanent Marker", size: 16, relativeTo: .body)
    static let symbolSize: CGFloat = 14

    @ViewBuilder
    var content: some View {
        if let systemImage {
            Image(systemName: systemImage)
                .font(.system(size: Self.symbolSize, weight: .semibold))
        } else {
            Text(initial)
                .font(Self.font)
        }
    }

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
        DSBadge(systemImage: "sparkles", tint: .cobalt)
    }
    .padding()
    .background(DSColor.background)
}

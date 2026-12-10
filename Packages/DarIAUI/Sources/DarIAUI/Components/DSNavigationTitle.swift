import SwiftUI

/// Tappable title of a navigation bar: the title in the display font and, under it, a subtitle with
/// an up-down chevron that tells the user it opens a picker. It runs an action, or pushes a navigation value when the
/// picker is a screen of its own. Every text is passed already localised.
public struct DSNavigationTitle: View {
    private let title: String
    private let subtitle: String
    private let accessibilityText: String
    /// Wraps the label in the control that opens the picker: a button or a navigation link.
    private let control: @MainActor (AnyView) -> AnyView

    public init(
        _ title: String,
        subtitle: String,
        accessibilityLabel: String? = nil,
        action: @escaping @MainActor () -> Void
    ) {
        self.title = title
        self.subtitle = subtitle
        self.accessibilityText = accessibilityLabel ?? "\(title), \(subtitle)"
        self.control = { label in AnyView(Button(action: action) { label }) }
    }

    /// Pushes `value` on the navigation stack when tapped, like `NavigationLink(value:)`.
    public init(
        _ title: String,
        subtitle: String,
        accessibilityLabel: String? = nil,
        value: some Hashable
    ) {
        self.title = title
        self.subtitle = subtitle
        self.accessibilityText = accessibilityLabel ?? "\(title), \(subtitle)"
        self.control = { label in AnyView(NavigationLink(value: value) { label }) }
    }

    public var body: some View {
        control(AnyView(label))
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(accessibilityText)
            .accessibilityAddTraits(.isButton)
    }
}

private extension DSNavigationTitle {
    static let chevronSize: CGFloat = 9
    /// Long connection names shrink a little before they are truncated.
    static let minimumScale: CGFloat = 0.75

    var label: some View {
        VStack(spacing: 0) {
            Text(title)
                .font(DSTypeScale.navTitle)
                .foregroundStyle(DSColor.textPrimary)
            HStack(spacing: DSSpacing.xSmall) {
                Text(subtitle)
                    .font(DSTypeScale.sectionHeader)
                    .lineLimit(1)
                    .minimumScaleFactor(Self.minimumScale)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: Self.chevronSize, weight: .bold))
            }
            .foregroundStyle(DSColor.textSecondary)
        }
        .padding(.horizontal, DSSpacing.small)
        .frame(minHeight: DSSpacing.tapMin)
        .contentShape(Rectangle())
    }
}

#Preview {
    DSNavigationTitle("DarIA", subtitle: "Claude · nube") {}
        .padding()
        .background(DSColor.background)
}

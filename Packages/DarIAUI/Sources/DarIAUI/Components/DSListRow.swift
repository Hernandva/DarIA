import SwiftUI

/// Row with an optional leading badge, a title, an optional subtitle, an optional trailing value (a status such as
/// «Connected») and an optional chevron, or a checkmark when it is the selected option of a list.
/// `.localized(_:)` localises the title.
public struct DSListRow: View, DSLocalizableText {
    public var text: String
    private let subtitle: String?
    private let showsChevron: Bool
    private let isSelected: Bool
    private let badge: DSBadge?
    private let value: String?

    public init(
        _ text: String = "",
        subtitle: String? = nil,
        badge: DSBadge? = nil,
        value: String? = nil,
        showsChevron: Bool = false,
        isSelected: Bool = false
    ) {
        self.text = text
        self.badge = badge
        self.value = value
        self.subtitle = subtitle
        self.showsChevron = showsChevron
        self.isSelected = isSelected
    }

    public var body: some View {
        HStack(spacing: DSSpacing.space3) {
            if let badge {
                badge
            }
            VStack(alignment: .leading, spacing: DSSpacing.xSmall) {
                Text(text)
                    .font(DSFont.body)
                    .foregroundStyle(DSColor.textPrimary)
                if let subtitle {
                    Text(subtitle)
                        .font(DSFont.footnote)
                        .foregroundStyle(DSColor.textSecondary)
                }
            }
            Spacer(minLength: 0)
            if let value {
                Text(value)
                    .font(DSFont.footnote)
                    .foregroundStyle(DSColor.textSecondary)
            }
            if isSelected {
                Image(systemName: "checkmark")
                    .foregroundStyle(DSColor.accent)
                    .accessibilityHidden(true)
            }
            if showsChevron {
                Image(systemName: "chevron.right")
                    .foregroundStyle(DSColor.textSecondary)
            }
        }
        .padding(.horizontal, DSSpacing.medium)
        .frame(minHeight: DSSpacing.tapMin)
        .padding(.vertical, DSSpacing.xSmall)
        .background(DSColor.surface)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#Preview {
    VStack(spacing: 0) {
        DSListRow("Account", subtitle: "Signed in", showsChevron: true)
        DSListRow("Privacy", showsChevron: true)
        DSListRow("Apple Intelligence", badge: DSBadge("A", tint: .mahogany), isSelected: true)
        DSListRow("Gemini", badge: DSBadge("G", tint: .moss), value: "Add")
    }
}

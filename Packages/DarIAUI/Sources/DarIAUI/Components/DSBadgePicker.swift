import SwiftUI

/// Control that shows only the `DSBadge` of the current choice of a picker, such as the provider of a chat, in a
/// 44 pt tap area, and opens the picker when tapped. It runs an action, or pushes a navigation value when the picker
/// is a screen of its own. The badge shows no text to VoiceOver, so `accessibilityLabel` names the choice.
public struct DSBadgePicker: View {
    private let badge: DSBadge
    private let accessibilityText: String
    /// Wraps the badge in the control that opens the picker: a button or a navigation link.
    private let control: @MainActor (AnyView) -> AnyView

    public init(_ badge: DSBadge, accessibilityLabel: String, action: @escaping @MainActor () -> Void) {
        self.badge = badge
        self.accessibilityText = accessibilityLabel
        self.control = { label in AnyView(Button(action: action) { label }) }
    }

    /// Pushes `value` on the navigation stack when tapped, like `NavigationLink(value:)`.
    public init(_ badge: DSBadge, accessibilityLabel: String, value: some Hashable) {
        self.badge = badge
        self.accessibilityText = accessibilityLabel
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

private extension DSBadgePicker {
    var label: some View {
        badge
            .frame(width: DSSpacing.tapMin, height: DSSpacing.tapMin)
            .contentShape(Rectangle())
    }
}

#Preview {
    DSBadgePicker(DSBadge("C", tint: .mustard), accessibilityLabel: "Claude") {}
        .padding()
        .background(DSColor.background)
}

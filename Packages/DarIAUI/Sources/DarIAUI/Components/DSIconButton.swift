import SwiftUI

/// Icon-only button with a 44 pt tap area, tinted with `accent`. It runs an action, or pushes a navigation value.
/// `.localized(_:)` localises its accessibility label.
public struct DSIconButton: View, DSLocalizableText {
    /// Accessibility label: the button shows no text.
    public var text: String
    private let systemImage: String
    /// Wraps the icon in the control: a button or a navigation link.
    private let control: @MainActor (AnyView) -> AnyView

    public init(systemImage: String, label: String = "", action: @escaping @MainActor () -> Void) {
        self.systemImage = systemImage
        self.text = label
        self.control = { icon in AnyView(Button(action: action) { icon }) }
    }

    /// Pushes `value` on the navigation stack when tapped, like `NavigationLink(value:)`.
    public init(systemImage: String, label: String = "", value: some Hashable) {
        self.systemImage = systemImage
        self.text = label
        self.control = { icon in AnyView(NavigationLink(value: value) { icon }) }
    }

    public var body: some View {
        control(AnyView(icon))
            .buttonStyle(.plain)
            .accessibilityLabel(text)
    }
}

private extension DSIconButton {
    static let iconSize: CGFloat = 20

    var icon: some View {
        Image(systemName: systemImage)
            .font(.system(size: Self.iconSize, weight: .regular))
            .foregroundStyle(DSColor.accent)
            .frame(width: DSSpacing.tapMin, height: DSSpacing.tapMin)
            .contentShape(Rectangle())
    }
}

#Preview {
    HStack {
        DSIconButton(systemImage: "line.3.horizontal", label: "Menu") {}
        DSIconButton(systemImage: "square.and.pencil", label: "New chat") {}
    }
    .padding()
    .background(DSColor.background)
}
